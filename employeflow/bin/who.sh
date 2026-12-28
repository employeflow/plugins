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
