#!/bin/sh
# done.sh (Stop hook, 0.28 §1e, Malte 1 Dec 2026: "How are the goals, results, needs you … going to be always shown?"):
# the owner's Results must not depend on an employee remembering to hand a task in.
# When this session STARTED a task (employeflow_start_task) and has not handed anything in since (finish_task, deliver,
# hand_off or ask_approval), it asks Claude ONCE to do so before the turn ends (an unfinished task simply stays open).
# It keeps one small note per session (~/.config/employeflow/handin-<session>.last) so it never asks twice. Once per started task: a second turn of
# the same task is not asked again, and Claude Code's own stop_hook_active means it can never loop.
# It reads this session's own transcript on this computer and sends NOTHING anywhere. It prints nothing otherwise and
# always exits 0.
IN=$(cat)
val() { printf '%s' "$IN" | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -n 1; }
# 0.35.3 (Windows): a path from the hook's JSON on Windows reads C:\\Users\\... (escaped); Git Bash wants /c/Users/...
wp() { case "$1" in [A-Za-z]:*) P=$(printf '%s' "$1" | sed 's/\\\\/\//g'); command -v cygpath >/dev/null 2>&1 && P=$(cygpath -u "$P" 2>/dev/null || printf '%s' "$P"); printf '%s' "$P" ;; *) printf '%s' "$1" ;; esac; }
printf '%s' "$IN" | grep -q '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
CWD=$(wp "$(val cwd)")
[ -n "$CWD" ] && [ -r "$CWD/.employeflow.json" ] && grep -q '"post_office"[[:space:]]*:[[:space:]]*true' "$CWD/.employeflow.json" && exit 0
SID=$(val session_id)
case "$SID" in ""|*[!A-Za-z0-9-]*) exit 0 ;; esac
TP=$(wp "$(val transcript_path)"); [ -r "$TP" ] || exit 0
# 0.28.1: read only the transcript's end (the last 64 to 128 MB) (a 1 GB transcript took 25 s, longer than the hook may run). A task
# started before that window is not asked about (it never asks on a guess).
LIM=${EF_TRANSCRIPT_WINDOW:-67108864}; case "$LIM" in ""|*[!0-9]*) LIM=67108864 ;; esac
SZ=$(wc -c < "$TP" | tr -d ' ')
if [ "$SZ" -gt "$LIM" ]; then
  TMP=$(mktemp "${TMPDIR:-/tmp}/ef-done.XXXXXX") || exit 0; trap 'rm -f "$TMP"' EXIT
  dd if="$TP" bs="$LIM" skip=$((SZ / LIM - 1)) 2>/dev/null | sed '1d' > "$TMP" || exit 0   # seeks; first line cut: dropped
  TP="$TMP"
fi
# the last task start, by its tool call id, if nothing was handed in after it ("-" = nothing open)
OPEN=$(grep -F "__employeflow_" "$TP" | awk '
  /"type":"assistant"/ {
    rest = $0
    while (match(rest, /"type":"tool_use","id":"[A-Za-z0-9_-]*","name":"[A-Za-z0-9_.:-]*"/)) {
      seg = substr(rest, RSTART, RLENGTH); rest = substr(rest, RSTART + RLENGTH)
      tid = seg; sub(/^.*"id":"/, "", tid); sub(/".*$/, "", tid)
      nm = seg; sub(/^.*"name":"/, "", nm); sub(/"$/, "", nm)
      if (tid == "" || seen[tid]++) continue
      if (nm ~ /__employeflow_start_task$/) open = tid
      else if (nm ~ /__employeflow_(finish_task|deliver|hand_off|ask_approval)$/) open = ""
    }
  }
  END { print (open == "" ? "-" : open) }')
# 0.33 point 5 (Malte 21 Dec: "fully automatic, nobody types done"): while the team's work titles are on (this session's wt
# flag), work done by message is no longer asked about: the portal hands it in by itself from the turn's result line when
# the turn wrote files or pushed (marked "handed in by itself", one click hides it). With titles OFF (the default for new
# teams since 21 Dec, to save usage) there is no result line, so nothing could hand itself in: then the 0.31.5 reminder
# below still asks once, as before. Only a STARTED task is always asked about, because a task needs its own result.
# 0.31.5 (Malte 17 Dec: "I hope every single result is also being reported … I can only see 3"): most work comes by message,
# not as a task, and nobody was reminded then. Only for a team whose portal says so (this session's hi flag): when files were
# saved or changes pushed since the last hand-in, ask ONCE; again only after new work and an hour. Nothing is sent.
if [ "$OPEN" = "-" ]; then
  D="$HOME/.config/employeflow"; [ -e "$D/hi-$SID" ] || exit 0
  [ -e "$D/wt-$SID" ] && exit 0   # 0.33: titles on = the portal hands it in by itself from the result line
  R=$(LC_ALL=C grep -F -e '"name":"Write"' -e '"name":"Edit"' -e '"name":"MultiEdit"' -e 'git push' -e '__employeflow_' "$TP" | LC_ALL=C awk '
    /"type":"assistant"/ && /"type":"tool_use"/ { rest = $0
      while (match(rest, /"type":"tool_use","id":"[A-Za-z0-9_-]*","name":"[A-Za-z0-9_.:-]*"/)) {
        seg = substr(rest, RSTART, RLENGTH); rest = substr(rest, RSTART + RLENGTH)
        tid = seg; sub(/^.*"id":"/, "", tid); sub(/".*$/, "", tid); nm = seg; sub(/^.*"name":"/, "", nm); sub(/"$/, "", nm)
        if (tid == "" || seen[tid]++) continue
        if (nm ~ /__employeflow_(finish_task|deliver|hand_off|ask_approval)$/) { last = tid; work = ""; continue }
        nx = match(rest, /"type":"tool_use"/); inp = nx ? substr(rest, 1, nx) : rest
        if (nm == "Bash" && inp ~ /git push/) { work = tid; continue }
        if ((nm == "Write" || nm == "Edit" || nm == "MultiEdit") && match(inp, /"file_path":"[^"]*"/)) { f = substr(inp, RSTART, RLENGTH); gsub(/\\\\/, "/", f)   # 0.35.3: a Windows path
          if (f !~ /(NOTES|CLAUDE|MEMORY|INDEX)[.]md"|\/memory\/|\/skills\/|\/[.][^\/]+\/|\/tmp\/|scratchpad/) work = tid } } }
    END { print (last == "" ? "-" : last) " " (work == "" ? "-" : work) }')
  LAST=${R% *}; WORK=${R#* }; [ -n "$WORK" ] && [ "$WORK" != "-" ] || exit 0
  case "$LAST$WORK" in *[!A-Za-z0-9_-]*) exit 0 ;; esac
  S="$D/work-$SID.last"; NOW=$(date +%s)
  if [ -r "$S" ]; then read -r L0 W0 T0 < "$S"; case "$T0" in ""|*[!0-9]*) T0=0 ;; esac
    [ "$W0" = "$WORK" ] && exit 0
    [ "$L0" = "$LAST" ] && [ $((NOW - T0)) -lt 3600 ] && exit 0
  fi
  mkdir -p "$D" 2>/dev/null; printf '%s %s %s\n' "$LAST" "$WORK" "$NOW" > "$S" 2>/dev/null || exit 0
  printf '%s\n' '{"decision":"block","reason":"Employeflow: since your last hand-in this session saved files or pushed changes that are not in the owner'"'"'s Results. If something is finished and worth knowing for the owner, hand it in now with employeflow_deliver: one entry per finished piece, a title in plain words, the right type; never the same thing twice. If it waits for the owner'"'"'s yes or is there for them to look at, also put it in their Inbox with employeflow_for_owner. If it was only a step, just end the turn and do not mention this."}'
  exit 0
fi
case "$OPEN" in *[!A-Za-z0-9_-]*) exit 0 ;; esac
D="$HOME/.config/employeflow"; S="$D/handin-$SID.last"
[ -r "$S" ] && [ "$(head -n 1 "$S")" = "$OPEN" ] && exit 0
mkdir -p "$D" 2>/dev/null; printf '%s\n' "$OPEN" > "$S" 2>/dev/null || exit 0
printf '%s\n' '{"decision":"block","reason":"Employeflow: you started a task in this session and have not handed it in. If it is finished, call employeflow_finish_task with the result. If it needs the owner, call employeflow_ask_approval. If it is not finished yet, just end the turn: the task stays open and the owner sees it as in progress. (Asked once per task.)"}'
exit 0
