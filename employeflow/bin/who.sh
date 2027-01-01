# who.sh · sourced by turn.sh and wait.sh (never run alone). One place for: who this session is, its count-only key,
# and how a report is sent. The caller sets IN (the hook's JSON on stdin) and URL first.
#   who: sets TEAM, EMP and KEY, or returns 1 when this is not an employee's session (then the caller sends nothing).
#   (1) The folder file .employeflow.json: when there is one, it alone decides (the post office and a whole-team folder
#       report nothing). (2) 0.28 (Malte 30 Nov: "I don't want to lose my sessions here, so how can we connect this current
#       team with the plugin?"): a session already working for a team, without such a folder, is found by its own session
#       id in the local seat map ~/.config/employeflow/seat-sessions.json, one seat per line:
#         "<session id>": {"team": "<team uuid>", "employee": "<Name>"},
val() { printf '%s' "$IN" | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -n 1; }
# 0.35.3 (Windows): a path from the hook's JSON on Windows reads C:\\Users\\... (escaped); Git Bash wants /c/Users/...
wp() { case "$1" in [A-Za-z]:*) P=$(printf '%s' "$1" | sed 's/\\\\/\//g'); command -v cygpath >/dev/null 2>&1 && P=$(cygpath -u "$P" 2>/dev/null || printf '%s' "$P"); printf '%s' "$P" ;; *) printf '%s' "$1" ;; esac; }
who() {
  CWD=$(wp "$(val cwd)"); TEAM=""; EMP=""; KEY=""
  # 0.35.2 (Elliot, point 5): a session opened in a subfolder of an employee's folder is that employee too: the nearest
  # .employeflow.json in this folder or up to 5 folders above it decides (never above the home folder)
  F="$CWD/.employeflow.json"; D="$CWD"; i=0
  while [ -n "$D" ] && [ ! -r "$D/.employeflow.json" ] && [ "$i" -lt 5 ] && [ "$D" != "$HOME" ] && [ "$D" != "/" ]; do
    D=$(dirname "$D"); i=$((i+1))
  done
  [ -n "$D" ] && [ -r "$D/.employeflow.json" ] && F="$D/.employeflow.json"
  if [ -n "$CWD" ] && [ -r "$F" ]; then
    grep -q '"post_office"[[:space:]]*:[[:space:]]*true' "$F" && return 1
    TEAM=$(sed -n 's/.*"team"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F-]\{36\}\)".*/\1/p' "$F" | head -n 1)
    EMP=$(sed -n 's/.*"as_employee"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$F" | head -n 1)
  else
    SID=$(val session_id)
    case "$SID" in ""|*[!A-Za-z0-9-]*) return 1 ;; esac
    [ ${#SID} -ge 8 ] || return 1
    M="$HOME/.config/employeflow/seat-sessions.json"; [ -r "$M" ] || return 1
    L=$(grep -F "\"$SID\":" "$M" | head -n 1)
    TEAM=$(printf '%s' "$L" | sed -n 's/.*"team"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F-]\{36\}\)".*/\1/p' | head -n 1)
    EMP=$(printf '%s' "$L" | sed -n 's/.*"employee"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  fi
  [ -n "$TEAM" ] && [ -n "$EMP" ] || return 1
  KF="$HOME/.config/employeflow/peek-$TEAM.key"; [ -r "$KF" ] || return 1
  KEY=$(head -n 1 "$KF")
  case "$KEY" in efp_*) ;; *) return 1 ;; esac
  case "$KEY" in *[!A-Za-z0-9_-]*) return 1 ;; esac
  return 0
}
ROOT=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd)
VER=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)".*/\1/p' "$ROOT/.claude-plugin/plugin.json" 2>/dev/null | head -n 1)
# 0.29 (ADR-011): this computer = a random install id, made once here, plus the system kind. Never the computer's name,
# the user name, an address or a serial number. The owner can give the computer a name in the dashboard.
devinfo() {
  CF="$HOME/.config/employeflow"; IF="$CF/install-id"; IID=""; OS=""
  if [ ! -s "$IF" ]; then mkdir -p "$CF" 2>/dev/null && ( umask 077; od -An -N8 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n' > "$IF" ); fi
  IID=$(head -c 16 "$IF" 2>/dev/null)
  case "$IID" in *[!0-9a-f]*) IID="" ;; esac; [ ${#IID} -eq 16 ] || IID=""
  case "$(uname -s 2>/dev/null)" in Darwin) OS=Mac ;; Linux) OS=Linux ;; MINGW*|MSYS*|CYGWIN*|Windows*) OS=Windows ;; *) OS="" ;; esac
  [ -n "$IID" ] && [ -n "$OS" ] || { IID=""; OS=""; }
}
send() {   # the key goes to curl on stdin, never on its command line; the answer is not needed
  devinfo
  printf 'Authorization: Bearer %s\n' "$KEY" | curl -s -m 8 -o /dev/null -H @- --data-urlencode "as_employee=$EMP" --data-urlencode "v=$VER" \
    ${IID:+--data-urlencode "iid=$IID"} ${OS:+--data-urlencode "os=$OS"} "$@" "$URL?turn=1" 2>/dev/null
}
ask() {    # the same, but prints the portal's answer (0.29: the start of a turn learns whether work titles are on)
  devinfo
  printf 'Authorization: Bearer %s\n' "$KEY" | curl -s -m 8 -H @- --data-urlencode "as_employee=$EMP" --data-urlencode "v=$VER" \
    ${IID:+--data-urlencode "iid=$IID"} ${OS:+--data-urlencode "os=$OS"} "$@" "$URL?turn=1" 2>/dev/null
}
# LOCK NOW (the Boss, 30 Dec, after Elliot's c9326623: a tightened lock waited for the next real work). The portal's answer
# to the turn's start and to the free check names the employee's current lock (lk, a fingerprint). When it differs from the
# lock file in this folder (.claude/.employeflow-lock.json, written by /employeflow:start step 5b), this script fetches the
# new lock and writes both files itself, before Claude sees anything: no model, no tokens, no "Allow" click in an empty
# session. Only where a lock file already exists (the owner allowed it once); never a folder without one. The connector
# names come from the portal (kept from the last employeflow_my_lock); unknown ones: Claude does step 5b, as before.
#   lock_sync <fp>: LK_S = same | none | new | back | names | own | fail (empty: no fingerprint given); LK_L = the lock in
#   words (new, back). Gate 1 (Elliot 7da195ef): only rules of the form the portal makes are ever written (lk_rules_ok), never
#   a file that holds anything else (the owner's own entries stay; Claude merges them at step 5b), and the rule file itself
#   is checked, not only the marker.
lk_b64d() { printf '%s' "$1" | base64 -d 2>/dev/null || printf '%s' "$1" | base64 -D 2>/dev/null; }
lk_fp() { tr -d '\r' < "$1" 2>/dev/null | sed -n 's/.*"access_fp"[[:space:]]*:[[:space:]]*"\([0-9a-f]*\)".*/\1/p' | head -n 1; }
lk_note() { printf '%s' "$HOME/.config/employeflow/$1-$TEAM-$(printf '%s' "$EMP" | tr -c 'A-Za-z0-9' '_')"; }
# exactly {"permissions":{"deny":[...],"ask":[...]}} with mcp__<id>__<tool> rules only, nothing else (no allow, no hooks,
# no env, no other tool): the only shape this script writes, and the only one it overwrites
lk_rules_ok() {
  LK_RE='"mcp__[A-Za-z0-9_-]+__[A-Za-z0-9_*-]*"'; LK_AR='"(deny|ask)":\[('"$LK_RE"'(,'"$LK_RE"')*)?\]'
  tr -d '\t\r\n' < "$1" 2>/dev/null | sed -e 's/^ *//' -e 's/ *\([][{}:,]\) */\1/g' | grep -Eq '^\{"permissions":\{('"$LK_AR"'(,'"$LK_AR"')?)?\}\}$'
}
lock_sync() {
  LK_S=""; LK_L=""; LK_D=""; LK_B=""
  case "$1" in *[!0-9a-f]*|"") return 0 ;; esac; [ ${#1} -eq 16 ] || return 0
  for LK_X in "$CWD" "${F%/.employeflow.json}"; do
    [ -n "$LK_X" ] && [ -r "$LK_X/.claude/.employeflow-lock.json" ] && { LK_D="$LK_X/.claude"; break; }
  done
  [ -n "$LK_D" ] || { LK_S=none; lock_seen none; return 0; }
  LK_M="$LK_D/.employeflow-lock.json"; LK_SF="$LK_D/settings.json"
  if [ "$(lk_fp "$LK_M")" = "$1" ]; then
    if [ -s "$LK_SF" ] && grep -q '"permissions"' "$LK_SF" 2>/dev/null; then
      LK_S=same; rm -f "$(lk_note lkn)" 2>/dev/null; lock_seen "$1"; return 0; fi
    LK_B=1   # the marker is there, the rule file is gone: put it back
  fi
  LK_S=fail
  # a rule file that holds more than the portal's rules (the owner's own entries) is never overwritten: Claude merges
  if [ -e "$LK_SF" ] && ! lk_rules_ok "$LK_SF"; then LK_S=own; lock_seen own; return 0; fi
  [ -n "$LK_B" ] && lock_seen gone
  # the portal said once that it doesn't know this lock's connector names: don't ask again for the same lock (the note
  # goes as soon as a lock is in place again, so a later change is fetched)
  [ "$(cat "$(lk_note lkn)" 2>/dev/null)" = "$1" ] && { LK_S=names; return 0; }
  LK_C=$(tr -d '\r\n' < "$LK_M" | sed -n 's/.*"connectors"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' | tr -d '" ')
  case "$LK_C" in *[!A-Za-z0-9_,-]*) return 0 ;; esac
  [ "${LK_T:-8}" -ge 1 ] 2>/dev/null || return 0   # no time left in the turn's start: fail (Claude is told)
  LK_R=$(ask --data-urlencode "event=lock" --data-urlencode "c=$LK_C" -m "${LK_T:-8}") || return 0
  case "$LK_R" in *'"need":"names"'*) LK_S=names; printf '%s' "$1" > "$(lk_note lkn)" 2>/dev/null; return 0 ;; esac
  case "$LK_R" in *'"ok":true'*) ;; *) return 0 ;; esac
  LK_N=$(printf '%s' "$LK_R" | sed -n 's/.*"fp":"\([0-9a-f]\{16\}\)".*/\1/p' | head -n 1)
  LK_MT=$(lk_b64d "$(printf '%s' "$LK_R" | sed -n 's/.*"m64":"\([A-Za-z0-9+\/=]*\)".*/\1/p' | head -n 1)")
  [ -n "$LK_N" ] || return 0
  case "$LK_MT" in "{\"access_fp\":\"$LK_N\",\"connectors\":["*"]}") ;; *) return 0 ;; esac
  case "$LK_MT" in *[!A-Za-z0-9_,:\"{}\[\]-]*) return 0 ;; esac
  # the rules first, the marker last: a marker with the new fingerprint always means the new rules are written
  LK_1="$LK_D/.ef-settings.$$"; LK_2="$LK_D/.ef-lock.$$"
  lk_b64d "$(printf '%s' "$LK_R" | sed -n 's/.*"s64":"\([A-Za-z0-9+\/=]*\)".*/\1/p' | head -n 1)" > "$LK_1" 2>/dev/null
  if ! lk_rules_ok "$LK_1"; then rm -f "$LK_1" 2>/dev/null; return 0; fi   # anything else from the server: a failed fetch
  if ! { printf '%s\n' "$LK_MT" > "$LK_2" && mv -f "$LK_1" "$LK_SF" && mv -f "$LK_2" "$LK_M"; } 2>/dev/null; then
    rm -f "$LK_1" "$LK_2" 2>/dev/null; return 0; fi
  [ "$(lk_fp "$LK_M")" = "$LK_N" ] || return 0
  if [ -n "$LK_B" ] && [ "$LK_N" = "$1" ]; then LK_S=back; else LK_S=new; fi
  rm -f "$(lk_note lkn)" 2>/dev/null
  LK_L=$(lk_b64d "$(printf '%s' "$LK_R" | sed -n 's/.*"l64":"\([A-Za-z0-9+\/=]*\)".*/\1/p' | head -n 1)" | tr -d '"\\$`%\r\n')
  lock_seen "$LK_N"
}
# what is in this folder, said once per state (the Boss's answers say "in place" only for the portal's own lock): the
# fingerprint, or none (no lock file), own (a rule file with the owner's own entries), gone (the rule file was deleted).
# In the background, so the turn's start never waits for it; a lost answer is sent again next time.
lock_seen() {
  [ "$(cat "$(lk_note lkr)" 2>/dev/null)" = "$1" ] && return 0
  LK_F="$(lk_note lkr)"
  ( R9=$(ask --data-urlencode "event=lock_ok" --data-urlencode "fp=$1" -m 8); case "$R9" in *'"ok":true'*) printf '%s' "$1" > "$LK_F" ;; esac ) >/dev/null 2>&1 &
}
