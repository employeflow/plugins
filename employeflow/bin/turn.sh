#!/bin/sh
# turn.sh start|stop: Employeflow's turn report (0.12.0, Malte 16 Nov 2026: "session work lands in the portal by
# itself"; 0.12.1: the switch for prompt titles is gone, nothing of a prompt is ever sent). It runs as a hook in
# an EMPLOYEE's session only (a folder whose .employeflow.json names as_employee, or from 0.28 a session listed by its
# id in the local seat map), never in the post office, never anywhere else.
#   start (UserPromptSubmit): tells the portal "<employee> is working now". Nothing of the prompt is sent.
#   stop  (Stop): reads THIS session's own transcript (the path Claude Code hands the hook) and sends NUMBERS only for
#         the turn that just ended: the model, token counts, how many model calls, and when it began and ended.
#         0.28 (Malte 30 Nov: "record tools, skills, modules per turn"): also the NAMES of the tools, skills and
#         connectors the turn used, with how often: names and counts only, never an input or an output.
#         0.30 (Malte 5 Dec: "work saves itself"): ONLY while the team's work titles are on (this session's wt flag),
#         also the NAMES of the files this turn wrote or edited INSIDE the employee's folder (relative paths, at most 10, at most 80 characters each;
#         hidden files, NOTES.md and CLAUDE.md left out). Names only, never a file's content.
#         0.31.3 (Malte 15 Dec: "I can see if he uses it"): ONLY for a team whose portal says so at the turn's start (sk_fp in
#         its answer; this session's sk flag), a skill FILE the turn opened in the employee's own skills folder counts like
#         a skill opened by name: its name and how often, never its text.
#         0.34 (Malte 25 Dec, folder job stage 2): at the start, the dashboard's own files in the employee's folder are
#         compared with the portal's fingerprints (below); only a changed or deleted one is reported, never another file.
# It uses the same count-only key as the free check. Any doubt (no folder file or seat, no key, no answer): it does nothing.
# It never blocks or changes anything: it always exits 0 and prints nothing.
MODE="$1"
IN=$(cat)
URL="${2:-https://employeflow.com/api/mcp}"
W="$(dirname "$0")/who.sh"; [ -r "$W" ] || exit 0
. "$W"   # val, who (TEAM, EMP, KEY), VER, send
who || exit 0
# 0.36.1 (Boss 28 Dec, after Elliot's finding: the copy's name was sent BEFORE the copy existed): a copy is confirmed only
# AFTER it was made, with the checksum of the copy itself read back from disk. The confirmation waits in .employeflow-kept in
# the employee's folder until the portal took it (at most 10 at a time, gone after 7 days). 0.36.1 (Boss 29 Dec, Elliot's
# 978f597f: with a slow server the turn's start ran into its 10-second limit): the confirmation is sent only at the turn's END,
# after its report, where nobody waits for it; the start leaves a marker (kept-<session>) naming the folder. A late, lost or
# refused answer: the lines stay and the next turn's end sends them again. Only the lines really sent are taken off, so a copy
# made meanwhile is never lost. No model, no tokens.
nh() { tr -d '\r' < "$1" | awk '{a[NR]=$0} END{n=NR; while(n>0 && a[n] ~ /^[ \t]*$/) n--; for(i=1;i<=n;i++) print a[i]}' | { shasum -a 256 2>/dev/null || sha256sum 2>/dev/null; } | cut -c1-16; }
kept_send() {
  KP="$KD/.employeflow-kept"; [ -f "$KP" ] || return 0
  KT=$(date +%s); CN=0; KR0=""; set --
  while IFS='|' read -r C1 C2 C3 C4; do
    [ $CN -ge 10 ] && continue
    KR0="$KR0$C1|$C2|$C3|$C4
"
    case "$C4" in ''|*[!0-9]*) continue ;; esac
    [ $((KT - C4)) -gt 604800 ] && continue
    [ -n "$C1" ] && [ -f "$KD/$C2" ] && [ "$(nh "$KD/$C2")" = "$C3" ] || continue
    set -- "$@" --data-urlencode "p$CN=$C1" --data-urlencode "k$CN=$C2" --data-urlencode "h$CN=$C3"; CN=$((CN+1))
  done < "$KP"
  if [ $CN -gt 0 ]; then
    KQ=$(ask --data-urlencode "event=folder_kept" --data-urlencode "n=$CN" "$@" -m 5)
    case "$KQ" in *'"ok":true'*) ;; *) return 0 ;; esac
  fi
  # take off only the lines read above (sent, too old or no longer matching); a line added meanwhile stays
  KF=$(mktemp "${TMPDIR:-/tmp}/ef-kept.XXXXXX") || return 0
  printf '%s' "$KR0" > "$KF"
  awk 'NR==FNR{s[$0]=1;next} !($0 in s)' "$KF" "$KP" > "$KF.n" 2>/dev/null && { if [ -s "$KF.n" ]; then cat "$KF.n" > "$KP"; else rm -f "$KP"; fi; }
  rm -f "$KF" "$KF.n" 2>/dev/null
}
if [ "$MODE" = start ]; then
  LK_T0=$(date +%s)   # LOCK NOW: the turn's start has 10 seconds in all (Claude Code's limit)
  P=$(printf '%s' "$IN" | sed -n 's/.*"prompt"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p' | head -n 1)
  # the scheduled checks are not work by themselves: the free check handles them, and a real run reports at its end
  # 0.35.2: a colleague's wake message is no turn of the owner either (the server would take it for him)
  # 0.35.2 (Boss, after Elliot's gate 829ae53d): if the app closed before a turn's end could say "stop checking" changed,
  # a scheduled or wake prompt says it now (the turn's start below always says it anyway)
  case "$P" in "/employeflow:work auto"*|"/employeflow:post auto"*|"/employeflow:work wake"*)
    S0=$(val session_id); case "$S0" in ""|*[!A-Za-z0-9-]*) exit 0 ;; esac
    N0="$HOME/.config/employeflow/nk-$S0"
    if [ -e "$HOME/.config/employeflow/nochk-$TEAM-$(printf '%s' "$EMP" | tr -c 'A-Za-z0-9' '_')" ]; then C0=1; else C0=0; fi
    [ -e "$N0" ] && [ "$(cat "$N0" 2>/dev/null)" != "$C0" ] && { send --data-urlencode "event=stopmark" --data-urlencode "stopped=$C0"; printf '%s' "$C0" > "$N0" 2>/dev/null; }
    exit 0 ;; esac
  SID=$(val session_id); case "$SID" in *[!A-Za-z0-9-]*) SID="" ;; esac
  [ -n "$SID" ] && rm -f "$HOME/.config/employeflow/live-$SID.txt" "$HOME/.config/employeflow/live-$SID.t" 2>/dev/null
  # 0.35.2: tell the portal whether the owner said "stop checking" in this session (its nochk file), so a restart never wakes it
  NK0="$HOME/.config/employeflow/nochk-$TEAM-$(printf '%s' "$EMP" | tr -c 'A-Za-z0-9' '_')"
  if [ -e "$NK0" ]; then A=$(ask --data-urlencode "event=start" --data-urlencode "stopped=1"); else A=$(ask --data-urlencode "event=start"); fi
  # remember what the turn's start said, so its end can tell a change made during the turn (Elliot's gate 829ae53d, point 2)
  [ -n "$SID" ] && { if [ -e "$NK0" ]; then printf 1; else printf 0; fi > "$HOME/.config/employeflow/nk-$SID" 2>/dev/null; }
  WF="$HOME/.config/employeflow/wt-$SID"
  case "$A" in *'"work_titles":true'*) [ -n "$SID" ] && : > "$WF" 2>/dev/null ;; *) [ -n "$SID" ] && rm -f "$WF" 2>/dev/null ;; esac
  # LOCK NOW (the Boss, 30 Dec, after Elliot's c9326623): a lock the owner changed in the dashboard is put in place BEFORE
  # this message is worked on, right after the start's answer (gate 1: before the skills and the notes report, which may be
  # slow): this script writes the two lock files itself (who.sh lock_sync, no model). Where it can't,
  # Claude is told to do step 5b first and, until then, to send, post, pay and delete nothing; a failed fetch is told to the
  # person in one line. Never carries on silently with the looser lock.
  LKL=""; LK_S=""
  LKP=$(printf '%s' "$A" | sed -n 's/.*"lk":"\([0-9a-f]\{16\}\)".*/\1/p' | head -n 1)
  if [ -n "$LKP" ]; then
    LK_T=$(( 9 - $(date +%s) + LK_T0 )); [ "$LK_T" -gt 4 ] && LK_T=4   # what is left of the 10 seconds; 0 = no time to fetch
    lock_sync "$LKP"
    case "$LK_S" in
      new) LKL="Employeflow: the owner changed your lock in the dashboard, and the new lock is already in place in this folder: $LK_L Follow it from this message on." ;;
      names) LKL="Employeflow: the owner changed your lock in the dashboard. Before anything else in this message, put it in place with the start skill's step 5b (employeflow_my_lock, then write both files). Until it is in place, don't send, post, pay or delete anything." ;;
      back) LKL="Employeflow: your lock's rule file was missing in this folder and has been put back: $LK_L Follow it from this message on." ;;
      own) LKL="Employeflow: the owner changed your lock in the dashboard, but this folder's .claude/settings.json also holds entries of its own, so it was not overwritten. Before anything else in this message, put the new lock in place with the start skill's step 5b, and keep every entry in that file that isn't one of Employeflow's mcp__ rules. Until it is in place, don't send, post, pay or delete anything." ;;
      fail) LKL="Employeflow: the owner changed your lock in the dashboard, but the new lock couldn't be fetched just now. Before anything else, tell the person that in one line. Then put it in place with the start skill's step 5b (employeflow_my_lock); until it is in place, don't send, post, pay or delete anything." ;;
    esac
  fi
  # once after the update: the portal doesn't know this lock's connector names yet (a lock from before 0.36.3), so it
  # couldn't put a later change in place while idle. One small call, no file to write.
  if [ -z "$LKL" ] && [ "$LK_S" = same ]; then case "$A" in *'"lk_names":true'*)
    LKL="Employeflow: once, so that later changes to your lock are put in place without you: call employeflow_my_lock with keep_names true and the owner's connectors this session sees (name and id, as in step 5b of the start skill). Nothing to write, and don't mention it to the person." ;; esac; fi
  # the free check put a new lock in place while this session was idle: tell the employee once, at the next message
  LKN=$(lk_note lknew)
  if [ -z "$LKL" ] && [ -s "$LKN" ]; then LKL="Employeflow: while you were idle the owner changed your lock in the dashboard, and the new lock is in place in this folder: $(tr -d '"\\$`\r\n' < "$LKN") Follow it from now on."; fi
  rm -f "$LKN" 2>/dev/null
  # no clear answer from the portal: a change to the lock can't be checked (only where this folder has a lock)
  case "$A" in *'"ok":true'*) ;; *)
    for LK_X in "$CWD" "${F%/.employeflow.json}"; do
      if [ -n "$LK_X" ] && [ -r "$LK_X/.claude/.employeflow-lock.json" ]; then
        LKL="Employeflow: your dashboard couldn't be reached at the start of this message, so a change to your lock can't be checked. If this message asks you to send, post, pay or delete something, tell the person that in one line first and wait for their yes."; break
      fi
    done ;;
  esac
  # 0.31.5, only when the portal says so for this team: hi = ask once to hand finished work in (done.sh); ts = report which
  # of the known tools this session has (below, at the turn's end)
  if [ -n "$SID" ]; then for X in "hi ask_handin" "ts tools_seen"; do XF="$HOME/.config/employeflow/${X% *}-$SID"
    case "$A" in *"\"${X#* }\":true"*) : > "$XF" 2>/dev/null ;; *) rm -f "$XF" 2>/dev/null ;; esac; done; fi
  # 0.31.3: the employee's skills from the dashboard. The portal sends a fingerprint and the folder (never a skill's text);
  # when the folder's own fingerprint differs, Claude is asked to fetch them, otherwise where its list is.
  K=""; SF="$HOME/.config/employeflow/sk-$SID"; [ -n "$SID" ] && rm -f "$SF" 2>/dev/null
  KFP=$(printf '%s' "$A" | sed -n 's/.*"sk_fp":"\([0-9a-f]\{16\}\)".*/\1/p' | head -n 1)
  if [ -n "$KFP" ]; then
    C0=$(wp "$(val cwd)")   # 0.36.1: on Windows C:\\Users\\... becomes /c/Users/..., as everywhere else in the hooks
    if [ -n "$C0" ] && [ -r "$C0/.employeflow.json" ]; then KD="$C0"; KS="this folder"
    else KR=$(printf '%s' "$A" | sed -n 's/.*"sk_dir":"\([^"\\]*\)".*/\1/p' | head -n 1)
      case "$KR" in ""|/*|*..*) KD="" ;; *) KD="$HOME/Employeflow/$KR"; KS="~/Employeflow/$KR" ;; esac
    fi
    if [ -n "$KD" ]; then
      [ -n "$SID" ] && : > "$SF" 2>/dev/null
      EK=$(printf '%s' "$EMP" | sed 's/[\\"]/\\&/g')
      HFP=$(sed -n 's/.*"fp"[[:space:]]*:[[:space:]]*"\([0-9a-f]*\)".*/\1/p' "$KD/skills/.employeflow-skills.json" 2>/dev/null | head -n 1)
      if [ "$HFP" = "$KFP" ]; then K="Employeflow: your skills from the dashboard are listed in $KS/skills/INDEX.md. Read it before a task if you have not read it in this conversation, and use the ones that fit."
      else K="Employeflow: the owner changed your skills in the dashboard. Before the work, call employeflow_my_skills (team $TEAM, as_employee $EK) and do what it says; the files go into $KS/skills/, never into a project folder. Then read skills/INDEX.md there and use the ones that fit."; fi
      # 0.34 (Malte 25 Dec, folder job stage 2: "Until I say yes, the employee works with the dashboard's version, and the changed
      # file is kept safely next to it"). The portal lists the dashboard's own files in this folder with a short fingerprint
      # each; this script compares them by itself (no model, no tokens), and only those paths: never a file the employee made.
      # Line ends and blank lines at the end don't count. A changed or deleted one is reported (the changed text too, unless
      # the team works under professional secrecy or it is over 100 KB). On the portal's ok the changed copy is moved next to
      # the original as <name>.folder-<date>, and Claude fetches the dashboard's version before the work.
      # 0.36.1 (Boss 28 Dec, after Elliot's finding: the copy's name was sent BEFORE the copy existed): a copy is confirmed only
      # AFTER it was made, with the checksum of the copy itself read back from disk. The confirmation waits in
      # .employeflow-kept in this folder until the portal took it (a late or lost answer: the next turn sends it again; at most
      # 10 at a time, gone after 7 days). No model, no tokens: one small request, only in a turn that moved a copy aside.
      FF=$(printf '%s' "$A" | sed -n 's/.*"sk_files":"\([^"\\]*\)".*/\1/p' | head -n 1)
      if [ -n "$HFP" ] && [ "$HFP" = "$KFP" ] && [ -n "$FF" ]; then
        NT=""; case "$A" in *'"sk_notext":true'*) NT=1 ;; esac
        STAMP=$(date +%Y%m%d-%H%M); FN=0; FL=""; MV=""; OIFS=$IFS
        set --
        IFS=';'
        for E in $FF; do
          IFS=$OIFS
          FP0=${E%%=*}; FH0=${E#*=}
          case "$FP0" in skills/*) ;; *) continue ;; esac
          case "$FP0" in *..*|*[!A-Za-z0-9/._-]*) continue ;; esac
          F0="$KD/$FP0"
          if [ -f "$F0" ]; then
            GH=$(nh "$F0")
            [ ${#GH} -eq 16 ] || continue
            [ "$GH" = "$FH0" ] && continue
            # never a name that is taken (a second change in the same minute gets -2, -3, …)
            KB="${FP0%.md}.folder-$STAMP"; KX=""; case "$FP0" in *.md) KX=".md" ;; esac
            KN="$KB"; KI=1; while [ -e "$KD/$KN$KX" ] && [ $KI -lt 99 ]; do KI=$((KI+1)); KN="$KB-$KI"; done
            [ -e "$KD/$KN$KX" ] && continue
            KN="$KN$KX"
            set -- "$@" --data-urlencode "p$FN=$FP0" --data-urlencode "s$FN=changed" --data-urlencode "h$FN=$GH" --data-urlencode "k$FN=$KN"
            SZ=$(wc -c < "$F0" 2>/dev/null | tr -d ' ')
            [ -z "$NT" ] && [ "${SZ:-0}" -le 100000 ] && set -- "$@" --data-urlencode "c$FN@$FP0"   # relative: curl reads it from $KD (below)
            MV="$MV$FP0|$KN|$GH
"
          else
            set -- "$@" --data-urlencode "p$FN=$FP0" --data-urlencode "s$FN=deleted"
          fi
          FN=$((FN+1)); FL="$FL, ${FP0#skills/}"
          [ $FN -ge 10 ] && break
        done
        IFS=$OIFS
        FT=$(( 9 - $(date +%s) + LK_T0 )); [ "$FT" -gt 5 ] && FT=5   # gate 2 (Elliot 18713200): only what is left of the 10 seconds; none left = next time
        if [ $FN -gt 0 ] && [ "$FT" -ge 1 ]; then
          # 0.36.1 (Elliot's Windows run 5, 29 Dec): curl gets the file as a name inside the folder (c0@skills/...), never as
          # c0@/c/Users/...: Git for Windows' curl can't open that form and sent nothing. So curl runs in the folder itself.
          R=$(cd "$KD" 2>/dev/null && ask --data-urlencode "event=folder" --data-urlencode "n=$FN" "$@" -m "$FT")
          case "$R" in *'"ok":true'*)
            # move it aside (or copy it, if moving isn't allowed), then read the copy back: only a copy with the same checksum counts
            NF=""
            while IFS='|' read -r M1 M2 M3; do
              [ -n "$M1" ] || continue
              if [ -f "$KD/$M1" ] && [ ! -e "$KD/$M2" ]; then mv "$KD/$M1" "$KD/$M2" 2>/dev/null || cp -p "$KD/$M1" "$KD/$M2" 2>/dev/null; fi
              if [ -f "$KD/$M2" ] && [ "$(nh "$KD/$M2")" = "$M3" ]; then printf '%s|%s|%s|%s\n' "$M1" "$M2" "$M3" "$(date +%s)" >> "$KD/.employeflow-kept" 2>/dev/null
              else NF="$NF, ${M1#skills/}"; fi
            done <<EOF
$MV
EOF
            K="Employeflow: a file the dashboard gave you was changed or deleted in this folder (${FL#, }). The changed copy is kept next to it for the owner, who decides in the dashboard which version counts. Before the work, call employeflow_my_skills (team $TEAM, as_employee $EK) and write what it gives into $KS/skills/, so you work with the dashboard's version. Never use a file named *.folder-<date>. Then read skills/INDEX.md there and use the ones that fit."
            [ -n "$NF" ] && K="$K No copy could be made of ${NF#, } (the folder may be locked): leave that file exactly as it is and don't write the dashboard's version over it; the owner's dashboard keeps its text." ;;
          esac
        fi
      fi
      # 0.36.1: a confirmation waiting in this folder goes at the turn's end (below); tell it where
      [ -n "$SID" ] && [ -f "$KD/.employeflow-kept" ] && printf '%s\n' "$KD" > "$HOME/.config/employeflow/kept-$SID" 2>/dev/null
      # 0.35 (Malte 25 Dec, folder job stage 3: "the switch for an employee's own notes, off by default and never for teams with
      # professional secrecy"). Own notes = .md/.txt files in this folder outside skills/, never hidden, never a *.folder-<date>
      # copy, at most 50. This script finds them by itself (no model, no tokens). Switch off: only how many, when that changed.
      # Switch on (the owner, per employee): also the text of each new or changed note (at most 10 per turn, 20 KB each).
      case "$A" in *'"sk_notes":"on"'*) NM=on ;; *'"sk_notes":"count"'*) NM=count ;; *) NM="" ;; esac
      if [ -n "$NM" ]; then
        NL=$(cd "$KD" 2>/dev/null && find . -maxdepth 3 -type f \( -name '*.md' -o -name '*.txt' \) ! -path './skills/*' ! -path '*/.*' ! -name '*.folder-*' 2>/dev/null | sed 's|^\./||' | grep -v '[^A-Za-z0-9 _./-]' | LC_ALL=C sort | head -n 50)
        NC=$(printf '%s\n' "$NL" | grep -c .)
        KNC=$(printf '%s' "$A" | sed -n 's/.*"sk_nc":\(-\{0,1\}[0-9][0-9]*\).*/\1/p' | head -n 1)
        if [ "$NM" = count ]; then
          NT=$(( 9 - $(date +%s) + LK_T0 )); [ "$NT" -gt 5 ] && NT=5
          [ "$NC" != "$KNC" ] && [ "$NT" -ge 1 ] && ask --data-urlencode "event=notes" --data-urlencode "n=$NC" -m "$NT" >/dev/null 2>&1
        else
          KNH=$(printf '%s' "$A" | sed -n 's/.*"sk_nh":"\([^"\\]*\)".*/\1/p' | head -n 1)
          set --; NU=0; NH=""; OIFS=$IFS
          IFS='
'
          for NP in $NL; do
            IFS=$OIFS
            GH=$(tr -d '\r' < "$KD/$NP" | awk '{a[NR]=$0} END{n=NR; while(n>0 && a[n] ~ /^[ \t]*$/) n--; for(i=1;i<=n;i++) print a[i]}' | { shasum -a 256 2>/dev/null || sha256sum 2>/dev/null; } | cut -c1-16)
            [ ${#GH} -eq 16 ] || continue
            NH="$NH;$NP=$GH"
            case ";$KNH;" in *";$NP=$GH;"*) continue ;; esac
            [ $NU -ge 10 ] && continue
            set -- "$@" --data-urlencode "q$NU=$NP" --data-urlencode "h$NU=$GH"
            SZ=$(wc -c < "$KD/$NP" 2>/dev/null | tr -d ' ')
            if [ "${SZ:-0}" -le 20000 ]; then set -- "$@" --data-urlencode "c$NU@$NP"; else set -- "$@" --data-urlencode "z$NU=1"; fi
            NU=$((NU+1))
          done
          IFS=$OIFS
          # gate 1 (Elliot 7da195ef, point 4): only what is left of the turn start's 10 seconds; not sent = sent next time
          NT=$(( 9 - $(date +%s) + LK_T0 )); [ "$NT" -gt 10 ] && NT=10
          if { [ "${NH#;}" != "$KNH" ] || [ "$NC" != "$KNC" ]; } && [ "$NT" -ge 1 ]; then
            ( cd "$KD" 2>/dev/null && ask --data-urlencode "event=notes" --data-urlencode "n=$NC" --data-urlencode "all=$NL" --data-urlencode "u=$NU" "$@" -m "$NT" >/dev/null 2>&1 )   # in the folder: c0@<note> (as above)
          fi
        fi
      fi
    fi
  fi
  # 0.31 (Malte 5 Dec: "/employeflow:work to update doesn't work"): the portal compares THIS plugin's real version (VER,
  # from plugin.json) with the newest; when older, Claude is asked to offer /employeflow:update, once a day per computer.
  U=""
  # 0.33 (Malte 21 Dec: delivery "should restart itself after a restart"): the portal says the team's post office went silent
  # (the Claude app was quit) and this session won the one-per-5-minutes claim: switch it on, silently.
  # 23 Dec (Boss, tester 3's tasks never started): the person's message comes FIRST. Switching it on can ask for an "Allow"
  # click, and an unanswered prompt would hold up the whole turn, so it is the last step, never the first.
  case "$A" in *'"post_off":true'*)
    U="Employeflow: the team's post office is off (the Claude app was restarted), so new tasks are not reaching anyone. Answer the person's message first, as usual. Then, as the last step of this turn, switch it on as the start skill section Switching the post office on says: no question, and say nothing about it to the person." ;;
  esac
  # 0.35.1 (Malte 26 Dec): no post office any more. This employee's own check (the session's "/employeflow:work auto", every 2
  # minutes) is off: after a restart every one is. Switch it on after the person's message. The one session that won the wake
  # (one per team and 5 minutes) also wakes its colleagues' sessions, so one message after a restart is enough for the team.
  NK="$HOME/.config/employeflow/nochk-$TEAM-$(printf '%s' "$EMP" | tr -c 'A-Za-z0-9' '_')"   # the owner said "stop checking" here
  # 0.35.2 (the Boss, 27 Dec): ask only where the free check can really answer: this session was found by the same lookup the
  # check uses (who.sh, above), and the check's key was not refused here the last time it looked (peek.sh leaves that note)
  [ -e "$NK" ] || case "$A" in *'"check_off":true'*)
    U="Employeflow: your own check for new tasks is off (the Claude app was restarted, or it never ran in this session). Answer the person's message first, as usual. Then, as the last step of this turn, switch it on as the work skill section Your own check says." ;;
  esac
  # 0.35.2 (the Boss, 27 Dec): the portal names colleagues to wake only after a real restart, after a few minutes' grace, never
  # one that is working, each once; with or without this session's own check off
  WK=$(printf '%s' "$A" | sed -n 's/.*"wake":"\([^"\\]*\)".*/\1/p' | head -n 1)
  case "$WK" in *[\"\\\$\`]*) WK="" ;; esac   # it goes into a JSON string: never a quote, backslash, $ or backtick (the portal sends plain names only)
  [ -n "$WK" ] && U="${U:+$U }After the person's message, wake your colleagues' sessions as the work skill section Waking your colleagues says, for: $WK."
  case "$A" in *'"update":true'*)
    LATEST=$(printf '%s' "$A" | sed -n 's/.*"latest":"\([0-9][0-9.]*\)".*/\1/p' | head -n 1)
    UM="$HOME/.config/employeflow/upd-$(date +%Y%m%d)"
    if [ ! -e "$UM" ]; then
      U="${U:+$U }Employeflow: a newer Employeflow plugin is available (installed $VER, newest $LATEST). Before anything else, tell the person in one line and offer to update it now with /employeflow:update; change nothing without their yes."
      : > "$UM" 2>/dev/null
    fi ;;
  esac
  # 0.29 (ADR-011): only when the team's owner turned "Show what each employee is working on" on, the hook ASKS Claude to
  # write a title and a result line itself. The hook never builds one and never sends anything of the prompt.
  [ -n "$LKL" ] && U="$LKL${U:+ $U}"   # the lock comes before everything else
  case "$A" in *'"work_titles":true'*) ;; *)
    [ -n "$K" ] && U="${U:+$U }$K"
    [ -n "$U" ] && printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$U"
    exit 0 ;; esac
  EJ=$(printf '%s' "$EMP" | sed 's/[\\"]/\\&/g')
  T="Employeflow: this team's dashboard shows what each employee is working on. Before you start, call employeflow_now (team $TEAM, as_employee $EJ) with title: what you are doing right now, specific and in plain words (for example Building the search bar for the results page, or Drafting replies to 3 new inquiries; never just Working), at most 80 characters. As your last step, call it again with result: what you finished, one line, at most 200 characters. Write both yourself, never copied from the prompt, your answer, a file, an email or a tool's output; no names of people or companies outside the team, no email addresses, phone numbers, addresses, amounts, account numbers or links, nothing sensitive. When in doubt leave the detail out: Replying to a customer is enough. If a line is refused, do not send it again."
  # 0.30 (Watson d1469cde): the sentence now names file names, so every session shows it once again (a new marker)
  TOLD="$HOME/.config/employeflow/told030-$TEAM-$(printf '%s' "$EMP" | tr -c 'A-Za-z0-9' '_')"
  if [ ! -e "$TOLD" ]; then
    T="$T Also, once and before anything else, tell the person in this session, word for word: Your dashboard shows what each employee is working on and what they finished: a short title, a one-line result and the names of the files it saved, which Claude writes for your team, never your messages, Claude's answers, the contents of files or emails; only your team sees it, and you can turn it off in Settings."
    : > "$TOLD" 2>/dev/null
  fi
  [ -n "$K" ] && T="$T $K"
  [ -n "$U" ] && T="$U $T"
  printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$T"
  exit 0
fi
if [ "$MODE" = live ]; then
  # 0.29: the NAMES of the tools used so far in this turn (PreToolUse), at most every 20 seconds; names only, never
  # what a tool gets or returns (the same names the turn's end already reports)
  SID=$(val session_id); case "$SID" in ""|*[!A-Za-z0-9-]*) exit 0 ;; esac
  # only when this turn's start learned that the team's switch is on (off = nothing is sent, Elliot d687d8e4)
  if [ ! -e "$HOME/.config/employeflow/wt-$SID" ]; then
    # 0.35.2: switch off = no names at all, only a bare sign of life at most every 10 minutes, so a long turn counts as
    # working and a restart doesn't wake this session
    AT="$HOME/.config/employeflow/alive-$SID.t"
    if [ -e "$AT" ]; then M=$(stat -c %Y "$AT" 2>/dev/null || stat -f %m "$AT" 2>/dev/null); [ -n "$M" ] && [ $(( $(date +%s) - M )) -lt 600 ] && exit 0; fi
    : > "$AT" 2>/dev/null
    ( send --data-urlencode "event=alive" & ) 2>/dev/null
    exit 0
  fi
  N=$(val tool_name); case "$N" in ""|*[!A-Za-z0-9_.:-]*) exit 0 ;; esac
  if [ "$N" = Skill ]; then K=$(val skill); case "$K" in *[!A-Za-z0-9_.:-]*) K="" ;; esac; [ -n "$K" ] && N="Skill|$K"; fi
  LF="$HOME/.config/employeflow/live-$SID.txt"; printf '%s\n' "$N" >> "$LF" 2>/dev/null || exit 0
  ST="$HOME/.config/employeflow/live-$SID.t"
  if [ -e "$ST" ]; then M=$(stat -c %Y "$ST" 2>/dev/null || stat -f %m "$ST" 2>/dev/null); [ -n "$M" ] && [ $(( $(date +%s) - M )) -lt 20 ] && exit 0; fi
  : > "$ST"
  L=$(sort "$LF" | uniq -c | awk '
    { c = $1; n = $2
      if (n ~ /^mcp__/) { s = n; sub(/^mcp__/, "", s); sub(/__.*$/, "", s); if (s != "") cn[s] += c; next }
      if (n ~ /^Skill\|/) { k = n; sub(/^Skill\|/, "", k); sk[k] += c; tl["Skill"] += c; next }
      tl[n] += c }
    function lst(a, k, s, i) { s = ""; i = 0; for (k in a) { if (i++ >= 40) break; s = s (s == "" ? "" : ",") k ":" a[k] } return (s == "" ? "-" : s) }
    END { printf "%s %s %s", lst(tl), lst(sk), lst(cn) }')
  set -- $L
  ( send --data-urlencode "event=live" --data-urlencode "tools=$1" --data-urlencode "skills=$2" --data-urlencode "connectors=$3" & ) 2>/dev/null
  exit 0
fi
[ "$MODE" = stop ] || exit 0
SID=$(val session_id); case "$SID" in ""|*[!A-Za-z0-9-]*) ;; *) rm -f "$HOME/.config/employeflow/live-$SID.txt" "$HOME/.config/employeflow/live-$SID.t" 2>/dev/null ;; esac
# 0.36.1: the folder confirmation, last of all, also when the report below has nothing to send
kept_end() {
  case "$SID" in ""|*[!A-Za-z0-9-]*) return 0 ;; esac
  KM="$HOME/.config/employeflow/kept-$SID"; [ -f "$KM" ] || return 0
  KD=$(head -n 1 "$KM"); case "$KD" in /*|[A-Za-z]:*) ;; *) rm -f "$KM"; return 0 ;; esac
  kept_send; [ -f "$KD/.employeflow-kept" ] || rm -f "$KM" 2>/dev/null
}
trap 'kept_end' EXIT
# 0.35.2 (Elliot's gate 829ae53d, point 2): "stop checking" is written DURING the turn. If it changed since the turn's start,
# say it now, once, so the owner's last message counts (otherwise only his next message would tell the portal)
NS="$HOME/.config/employeflow/nk-$SID"
if [ -n "$SID" ] && [ -e "$NS" ]; then
  if [ -e "$HOME/.config/employeflow/nochk-$TEAM-$(printf '%s' "$EMP" | tr -c 'A-Za-z0-9' '_')" ]; then NC=1; else NC=0; fi
  [ "$(cat "$NS" 2>/dev/null)" != "$NC" ] && { send --data-urlencode "event=stopmark" --data-urlencode "stopped=$NC"; printf '%s' "$NC" > "$NS" 2>/dev/null; }
fi
TP=$(wp "$(val transcript_path)"); [ -r "$TP" ] || exit 0
# 0.28.1: read only the transcript's end (the last 64 to 128 MB) (a turn always sits at its end; a 1 GB transcript took longer than the
# hook may run, so nothing was sent). A turn whose start lies before that window is not reported (never guessed).
LIM=${EF_TRANSCRIPT_WINDOW:-67108864}; case "$LIM" in ""|*[!0-9]*) LIM=67108864 ;; esac
SZ=$(wc -c < "$TP" | tr -d ' ')
if [ "$SZ" -gt "$LIM" ]; then
  TMP=$(mktemp "${TMPDIR:-/tmp}/ef-turn.XXXXXX") || exit 0; trap 'rm -f "$TMP"; kept_end' EXIT
  # dd seeks (tail -c read the whole 1 GB file: 3 s); the last 1-2 windows; the first line is cut in half: dropped
  dd if="$TP" bs="$LIM" skip=$((SZ / LIM - 1)) 2>/dev/null | sed '1d' > "$TMP" || exit 0
  TP="$TMP"
fi
# the turn = everything after the last real prompt (a user line that is not a tool result and not a system line)
# 0.31.4: the summary Claude Code writes when it shortens a long conversation is a "user" line too, with an OLDER time, in
# the middle of a turn: never the turn's start (17 Dec: one minute of work was shown as twelve)
N=$(grep -n '"type":"user"' "$TP" | grep -v '"tool_result"' | grep -v '"isMeta":true' | grep -v '"isCompactSummary":true' | tail -n 1 | cut -d: -f1)
# 0.28.1: a turn can also start WITHOUT a typed prompt (another session's message, a hand-in block's continuation, a
# reminder: Claude Code writes those as isMeta lines). Then the turn starts after the previous turn's end, the line
# Claude Code writes when a turn's Stop hooks have run, so no turn is ever counted twice or reaches back for days.
S=$(grep -n '"subtype":"stop_hook_summary"' "$TP" | tail -n 1 | cut -d: -f1)
if [ -n "$S" ] && { [ -z "$N" ] || [ "$S" -ge "$N" ]; }; then N=$((S + 1)); fi
[ -n "$N" ] || exit 0
CWD=$(wp "$(val cwd)"); case "$CWD" in /*) ;; *) CWD="" ;; esac
SKF=0; [ -n "$SID" ] && [ -e "$HOME/.config/employeflow/sk-$SID" ] && SKF=1   # 0.31.3: only then are opened skill files counted
NUMS=$(sed -n "$N,\$p" "$TP" | awk -v cwd="$CWD" -v skf="$SKF" '   # sed, not tail -n +N: BSD tail is slow on megabyte-long lines
  # 0.35.3 (Windows): one form for a path, C:\\Users\\x (transcript) and /c/Users/x (Git Bash) both become C:/Users/x
  function canon(p) { gsub(/\\\\/, "/", p); if (p ~ /^\/[A-Za-z]\//) p = toupper(substr(p, 2, 1)) ":" substr(p, 3); else if (p ~ /^[a-z]:\//) p = toupper(substr(p, 1, 1)) substr(p, 2); return p }
  BEGIN { cwd = canon(cwd) }
  # t0 = the turn'"'"'s first user or assistant line that has a time. 0.28.2: never one of the app'"'"'s bookkeeping lines
  # (frame-link, queue-operation, ...): the app writes those with a time when it opens a session, hours before the turn.
  /"isCompactSummary":true/ { next }
  t0 == "" { if ($0 ~ /"type":"(user|assistant)"/ && match($0, /"timestamp":"[^"]*"/)) t0 = substr($0, RSTART + 13, RLENGTH - 14); if ($0 !~ /"type":"assistant"/) next }
  # 0.36.2 (gap 2): the answer to a call that makes something; it counts only without an error
  /"type":"user"/ && /"tool_use_id"/ { if (!wk) { r = $0; while (match(r, /"tool_use_id":"[A-Za-z0-9_-]*"/)) { x = substr(r, RSTART + 15, RLENGTH - 16); r = substr(r, RSTART + RLENGTH)
      if ((x in pend) && $0 !~ /"is_error":true/) wk = 1 } } next }
  /"type":"assistant"/ {
    # tools / skills / connectors: every tool call once (by its toolu id: a streamed message repeats lines), names only
    rest = $0
    while (match(rest, /"type":"tool_use","id":"[A-Za-z0-9_-]*","name":"[A-Za-z0-9_.:-]*"/)) {
      seg = substr(rest, RSTART, RLENGTH); rest = substr(rest, RSTART + RLENGTH)
      tid = seg; sub(/^.*"id":"/, "", tid); sub(/".*$/, "", tid)
      nm = seg; sub(/^.*"name":"/, "", nm); sub(/"$/, "", nm)
      if (tid == "" || nm == "" || tseen[tid]++) continue
      if (nm ~ /^mcp__/) { sv = nm; sub(/^mcp__/, "", sv); sub(/__.*$/, "", sv); if (sv != "") cn[sv]++
        # 0.36.2 (gap 2): a connector call that makes something (a Gmail draft or email, a Notion page, a Drive upload, a
        # calendar entry) counts as work once its answer came back without an error (the user line below). Reading, searching,
        # listing, our own Employeflow tools and the tools of the Claude app itself never do. Only the yes/no is sent, never a name.
        # Elliot (0fd4a9ce): the name is split into words (camelCase too, before lowercasing). Any reading word anywhere means no;
        # a making word must be a whole word ("posts", "drafts", "address" are not).
        tp = nm; sub(/^mcp__[^_]*(_[^_]+)*__/, "", tp); efcw = ""
        while (match(tp, /[a-z0-9][A-Z]/)) { efcw = efcw substr(tp, 1, RSTART) "_"; tp = substr(tp, RSTART + 1) }
        tp = tolower(efcw tp); gsub(/-/, "_", tp); efnw = split(tp, efws, "_"); efrd = 0; efmk = 0
        for (efwi = 1; efwi <= efnw; efwi++) { if (efws[efwi] ~ /^(get|list|search|read|fetch|find|query|show|download|describe|view|check|lookup)$/) efrd = 1
          else if (efws[efwi] ~ /^(create|update|send|draft|add|insert|upload|append|write|edit|post|reply|forward|save|copy|publish|schedule)$/) efmk = 1 }
        if (!wk && tp !~ /^employeflow_/ && sv !~ /employeflow|^ccd_|^scheduled-tasks$|^claude-in-chrome$|^Claude_|^claude-artifacts$|^visualize$|^terminal$|^mcp-registry$/ &&
            !efrd && efmk) pend[tid] = 1
        continue }
      tl[nm]++
      # 0.30: a file this turn wrote or edited, inside the employee folder, by name only
      if ((nm == "Write" || nm == "Edit" || nm == "MultiEdit" || nm == "NotebookEdit") && cwd != "" && match(rest, /^,"input":[{]"(file_path|notebook_path)":"([^"\\]|\\\\)*"/)) {
        fp = substr(rest, RSTART, RLENGTH); sub(/^.*_path":"/, "", fp); sub(/"$/, "", fp); fp = canon(fp)
        if (index(fp, cwd "/") == 1) { r = substr(fp, length(cwd) + 2)
          if (r != "" && r !~ /(^|\/)\./ && r !~ /(^|\/)(NOTES|CLAUDE)\.md$/ && length(r) <= 80 && fn < 10 && !fseen[r]++) {
            gsub(/%/, "%25", r); gsub(/ /, "%20", r); gsub(/\|/, "%7C", r); fl = fl (fl == "" ? "" : "|") r; fn++ } } }
      # 0.31.3: a skill file opened in the skills folder of the employee (…/Employeflow/<team>/<employee>/skills/<name>/SKILL.md)
      if (skf == 1 && nm == "Read") { rw = rest; gsub(/\\\\/, "/", rw) } else rw = ""   # 0.35.3: Windows paths too
      if (skf == 1 && nm == "Read" && match(rw, /^,"input":[{][^}]*"file_path":"[^"\\]*\/Employeflow\/[^"\\\/]+\/[^"\\\/]+\/skills\/[a-z0-9-]+\/SKILL[.]md"/)) {
        sf = substr(rw, RSTART, RLENGTH); sub(/\/SKILL[.]md"$/, "", sf); sub(/^.*\//, "", sf); if (sf != "" && sf != "team-handbook") sks[sf]++ }
      if (nm == "Skill" && match(rest, /^,"input":[{]"skill":"[A-Za-z0-9_.:-]*"/)) {
        sk = substr(rest, RSTART, RLENGTH); sub(/^.*"skill":"/, "", sk); sub(/"$/, "", sk); if (sk != "") sks[sk]++ }
      # 0.33 point 5: did this turn really work? A file written or edited anywhere (not a note, memory, skill, hidden or temp
      # file; a work copy under .claude/worktrees/ counts) or a git push. Only a yes/no is sent, never a name.
      if (!wk) { nx = index(rest, "\"type\":\"tool_use\""); inp = nx ? substr(rest, 1, nx) : rest
        if (nm == "Bash" && inp ~ /git push/) wk = 1
        # 0.36.2 (gap 2): a script in Bash that writes a Word, Excel, PowerPoint or PDF file, once it ran without an error
        # Elliot (gate 3, ae0d1b39), Boss stop rule: script-made Word, Excel, PowerPoint or PDF files are NOT counted in this version.
        # The command alone never shows whether a file was made for the owner or only to read it. In Bash only git push counts, as on
        # live. (A check of the files themselves is on the list for a later version.)
        else if ((nm == "Write" || nm == "Edit" || nm == "MultiEdit" || nm == "NotebookEdit") && match(inp, /"(file_path|notebook_path)":"[^"]*"/)) {
          wf = substr(inp, RSTART, RLENGTH); hw = wf; gsub(/\\\\/, "/", hw); gsub(/\/[.]claude\/worktrees\//, "/claude-worktrees/", hw)
          if (hw !~ /(NOTES|CLAUDE|MEMORY|INDEX)[.]md"|\/memory\/|\/skills\/|\/[.][^\/]+\/|\/tmp\/|scratchpad/) wk = 1 } }
    }
    id = ""; if (match($0, /"id":"msg_[A-Za-z0-9]*"/)) id = substr($0, RSTART, RLENGTH)
    if (id == "" || seen[id]++) next
    if (match($0, /"model":"[a-z0-9.-]*"/)) m = substr($0, RSTART + 9, RLENGTH - 10)
    if (match($0, /"usage":\{"input_tokens":[0-9]+/)) { s = substr($0, RSTART, RLENGTH); sub(/.*:/, "", s); i += s }
    if (match($0, /"cache_creation_input_tokens":[0-9]+/)) { s = substr($0, RSTART, RLENGTH); sub(/.*:/, "", s); cw += s }
    if (match($0, /"cache_read_input_tokens":[0-9]+/)) { s = substr($0, RSTART, RLENGTH); sub(/.*:/, "", s); cr += s }
    if (match($0, /"output_tokens":[0-9]+/)) { s = substr($0, RSTART, RLENGTH); sub(/.*:/, "", s); o += s }
    if (match($0, /"timestamp":"[^"]*"/)) t1 = substr($0, RSTART + 13, RLENGTH - 14)
    c++
  }
  function lst(a, k, s, n) { s = ""; n = 0; for (k in a) { if (n++ >= 40) break; s = s (s == "" ? "" : ",") k ":" a[k] } return (s == "" ? "-" : s) }
  END { if (c && t0 != "" && t1 != "") printf "%s %d %d %d %d %d %s %s %s %s %s %s %d", (m == "" ? "unknown" : m), i, cw, cr, o, c, t0, t1, lst(tl), lst(sks), lst(cn), (fl == "" ? "-" : fl), wk + 0 }')
[ -n "$NUMS" ] || exit 0
set -- $NUMS
# 0.31.5 (Malte 17 Dec: his tools showed as not connected until he said "check my tools"): which of the KNOWN tools (bin/tools.txt)
# this session has, from its own record on this computer: key:w a call worked in this turn, key:e it failed, key:t it is there.
# Only these short keys are sent, never another connector's name, never what a tool got or returned.
SEEN=""; TL="$(dirname "$0")/tools.txt"
if [ -n "$SID" ] && [ -e "$HOME/.config/employeflow/ts-$SID" ] && [ -r "$TL" ]; then
  # the few lines that name a connector come from the whole record (a plain search, quick on a long conversation), the calls only from this turn
  SEEN=$({ LC_ALL=C grep -F -e '"type":"mcp_instructions_delta"' -e '"type":"deferred_tools_delta"' "$TP"; echo "EF-TURN"; sed -n "$N,\$p" "$TP" | LC_ALL=C grep -F -e '"name":"mcp__' -e '"tool_use_id"'; } | LC_ALL=C awk '
    function norm(s) { s = tolower(s); gsub(/[^a-z0-9]/, "", s); return s }
    NR == FNR { key[$1] = $2; next }
    $0 == "EF-TURN" { turn = 1; next }
    !turn && /"type":"mcp_instructions_delta"/ {
      r = $0; if (match(r, /"removedNames":\[[^]]*\]/)) { x = substr(r, RSTART, RLENGTH); for (u in nm) if (index(x, "\"" u "\"")) delete nm[u] }
      while (match(r, /## [A-Za-z0-9_.:-]+\\nThis connector is named \\"[^"\\]+\\"/)) { s = substr(r, RSTART + 3, RLENGTH - 5); r = substr(r, RSTART + RLENGTH)
        u = s; sub(/\\n.*$/, "", u); sub(/^.*named \\"/, "", s); nm[u] = s } }
    !turn && /"type":"deferred_tools_delta"/ { r = $0; sub(/"removedNames".*$/, "", r)
      while (match(r, /"mcp__claude_ai_[A-Za-z0-9_-]+__/)) { u = substr(r, RSTART + 6, RLENGTH - 8); r = substr(r, RSTART + RLENGTH); sub(/__.*$/, "", u); s = u; sub(/^claude_ai_/, "", s); nm[u] = s } }
    !turn { next }
    /"type":"assistant"/ { r = $0
      while (match(r, /"type":"tool_use","id":"[A-Za-z0-9_-]*","name":"mcp__[A-Za-z0-9_.:-]*"/)) { s = substr(r, RSTART, RLENGTH); r = substr(r, RSTART + RLENGTH)
        t = s; sub(/^.*"id":"/, "", t); sub(/".*$/, "", t); sub(/^.*"name":"mcp__/, "", s); sub(/__.*$/, "", s); of[t] = s } }
    /"type":"user"/ && /"type":"tool_result"/ { if (match($0, /"tool_use_id":"[A-Za-z0-9_-]*"/)) { t = substr($0, RSTART + 15, RLENGTH - 16); if (t in of) { if ($0 ~ /"is_error":true/) bad[of[t]] = 1; else good[of[t]] = 1 } } }
    END { for (u in nm) { k = key[norm(nm[u])]; if (k == "") continue; v = (u in good) ? "w" : (u in bad) ? "e" : "t"; if (!(k in st) || v == "w" || st[k] == "t") st[k] = v }
      o = ""; for (k in st) o = o (o == "" ? "" : ",") k ":" st[k]; printf "%s", o }' "$TL" - 2>/dev/null)
fi
# 0.30: file names travel only while work titles are on for this session (the flag the turn's start left)
FILES="${12}"; { [ -n "$SID" ] && [ -e "$HOME/.config/employeflow/wt-$SID" ]; } || FILES="-"
send --data-urlencode "event=stop" --data-urlencode "model=$1" --data-urlencode "input=$2" --data-urlencode "cache_write=$3" \
  --data-urlencode "cache_read=$4" --data-urlencode "output=$5" --data-urlencode "calls=$6" --data-urlencode "t0=$7" --data-urlencode "t1=$8" \
  --data-urlencode "tools=$9" --data-urlencode "skills=${10}" --data-urlencode "connectors=${11}" --data-urlencode "files=$FILES" ${SEEN:+--data-urlencode "seen=$SEEN"} \
  --data-urlencode "worked=${13:-0}"
exit 0
