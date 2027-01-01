#!/bin/sh
# peek.sh [connect_code] [url] — Employeflow's idle check, run as a UserPromptSubmit hook.
# It runs on your computer BEFORE Claude sees a prompt. Only the exact scheduled prompt
# "/employeflow:work auto" is checked: if your portal has nothing waiting, the prompt is
# stopped and Claude never starts, so an empty check uses none of your plan. Every other
# prompt passes untouched and is never sent anywhere. Typing /employeflow:work by hand
# is never stopped.
# It uses only the count-only key /employeflow:start stored for this folder's team
# (~/.config/employeflow/peek-<team>.key, efp_...). Since 0.35.2 an employee's own check FAILS CLOSED: no key, a refused
# key, no internet or no clear answer stops the prompt with one plain line (free), see below. (The post office's
# "/employeflow:post auto" still lets the prompt go ahead on any doubt.)
# 0.10.1: the old 0.1 connect-code path (efb_, read from the plugin setting team_key) is gone;
# sign-in replaced it in 0.2 and the plugin declares no settings.
IN=$(cat)
# exactly "/employeflow:work auto" (trailing spaces/newlines allowed), never a prefix: a typed
# "/employeflow:work autopilot" is not checked
# 0.5.0: the team's post office runs "/employeflow:post auto" every minute; the same free check, for its employees
POST=0
if printf '%s' "$IN" | grep -q -E '"prompt" ?: ?"/employeflow:post auto( |\\n|\\r)*"'; then POST=1
else printf '%s' "$IN" | grep -q -E '"prompt" ?: ?"/employeflow:work auto( |\\n|\\r)*"' || exit 0; fi
URL="${2:-https://employeflow.com/api/mcp}"
# this plugin's version, sent with the check so the portal can say when a newer one exists (0.3.1); the Claude app never
# fetches a newer Employeflow plugin by itself
ROOT=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd)
VER=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)".*/\1/p' "$ROOT/.claude-plugin/plugin.json" 2>/dev/null | head -n 1)
QS="peek=1"; [ -n "$VER" ] && QS="peek=1&v=$VER"
# nothing waiting: stop the run, and say it if a newer plugin is ready (the steps come from the portal's answer)
idle() {
  case "$1" in *'"update":true'*)
    block "Employeflow: nothing waiting. A newer Employeflow plugin is ready: in a Code session type /employeflow:update, then restart the Claude app." ;;
  esac
  block "Employeflow: all quiet, nothing new. (This is the free check; nothing is wrong.)"
}
# 0.7.1: the app shows every stopped prompt; there is no silent stop (hooks docs, 3 Nov 2026). suppressOriginalPrompt at
# least leaves out the "Original prompt: /employeflow:… auto" line under each one.
block() { printf '{"decision":"block","reason":"%s","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","suppressOriginalPrompt":true}}\n' "$1"; exit 0; }
# SIGN-IN (0.2.0/0.3.0): the account's sign-in lives in Claude Code's own secure storage, which this hook cannot (and
# must not) read. /employeflow:start leaves a PEEK KEY instead: it can only count one team's waiting work. The team is
# the one in this folder's .employeflow.json (or the seat map, who.sh); its key is ~/.config/employeflow/peek-<team>.key.
# 0.35.3 (Windows): a path from the hook's JSON on Windows reads C:\\Users\\... (escaped); Git Bash wants /c/Users/...
wp() { case "$1" in [A-Za-z]:*) P=$(printf '%s' "$1" | sed 's/\\\\/\//g'); command -v cygpath >/dev/null 2>&1 && P=$(cygpath -u "$P" 2>/dev/null || printf '%s' "$P"); printf '%s' "$P" ;; *) printf '%s' "$1" ;; esac; }
CWD=$(wp "$(printf '%s' "$IN" | sed -n 's/.*"cwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)")
[ -n "$CWD" ] || CWD=$(pwd)
TEAM=$(sed -n 's/.*"team"[[:space:]]*:[[:space:]]*"\([0-9a-fA-F-]\{36\}\)".*/\1/p' "$CWD/.employeflow.json" 2>/dev/null | head -n 1)
KF=""; [ -n "$TEAM" ] && KF="$HOME/.config/employeflow/peek-$TEAM.key"
# 0.35.2 (the Boss, 27 Dec: "the free check is not free"): an employee's own check ("/employeflow:work auto") finds its
# session exactly as turn.sh does (who.sh: the folder file first, then the seat map by session id), so a session known only
# through the seat map is checked for free too. And it FAILS CLOSED: when the check can't answer for free (no employee
# found, no key, a refused key, no internet, no clear answer) the prompt is stopped (free) with one plain line, never let
# through as a paid turn every 2 minutes. A typed /employeflow:work is never stopped.
if [ "$POST" = 0 ]; then
  CF="$HOME/.config/employeflow"
  W="$(dirname "$0")/who.sh"
  [ -r "$W" ] || block "Employeflow: the free check can't run (a plugin file is missing). Nothing was checked and it cost nothing. Type /employeflow:update."
  . "$W"
  # a whole-team folder (its file names the team, no employee, not the post office) counts the whole team, as before
  who >/dev/null 2>&1; EMP=""   # sets F to the nearest folder file (who.sh, 0.35.2: parent folders too)
  if [ -r "$F" ] && [ -n "$TEAM" ] && ! grep -q '"as_employee"' "$F" && ! grep -q '"post_office"[[:space:]]*:[[:space:]]*true' "$F"; then
    KF="$HOME/.config/employeflow/peek-$TEAM.key"; KEY=$(head -n 1 "$KF" 2>/dev/null)
    case "$KEY" in efp_*) ;; *) block "Employeflow: there's no check key for this team on this computer, so the free check can't look. Nothing was checked and it cost nothing. Run /employeflow:start once to set it up." ;; esac
    case "$KEY" in *[!A-Za-z0-9_-]*) block "Employeflow: the check key for this team looks damaged. Nothing was checked and it cost nothing. Run /employeflow:start once to renew it." ;; esac
  else
    if ! who; then
      [ -n "$TEAM" ] && [ -n "$EMP" ] && block "Employeflow: there's no working check key for this team on this computer, so the free check can't look. Nothing was checked and it cost nothing. Run /employeflow:start once in this session to set it up."
      block "Employeflow: this session isn't linked to an employee, so the free check can't look. Nothing was checked and it cost nothing. To make it one, run /employeflow:start; to check by hand, type /employeflow:work."
    fi
  fi
  if [ -n "$EMP" ]; then set -- --data-urlencode "as_employee=$EMP"; Q2="$QS&chk=1"; else set --; Q2="$QS"; fi
  OUT=$(printf 'Authorization: Bearer %s\n' "$KEY" | curl -s -m 20 -G -w '\n%{http_code}' -H @- "$@" "$URL?$Q2") ||
    block "Employeflow: couldn't reach your dashboard just now (no internet?). Nothing was checked and it cost nothing; the next check tries again."
  C=$(printf '%s' "$OUT" | tail -n 1)
  case "$C" in
    # 0.35.2 (Elliot 0ad0997c point 1): no note on the computer any more; a refusal concerns this session only, never colleagues
    401) block "Employeflow: your dashboard refused this computer's check key for the team, so the free check can't look. Nothing was checked and it cost nothing. Run /employeflow:start once in this session to renew it." ;;
    403) block "Employeflow: ${EMP:-this employee} is no longer on this team in your dashboard, so this session's check has nothing to look for. Nothing was checked and it cost nothing. To turn this chat into another employee, run /employeflow:start." ;;
    200) ;;
    *) block "Employeflow: your dashboard didn't answer clearly just now. Nothing was checked and it cost nothing; the next check tries again." ;;
  esac
  # LOCK NOW (the Boss, 30 Dec): a lock the owner changed in the dashboard is put in place here, by this script (who.sh
  # lock_sync), with or without waiting work: no model, no tokens. A failure is tried again at the next check; the Boss's
  # answer says "not in place yet" until it is, and the next message to this employee tries too.
  if [ -n "$EMP" ]; then
    LKP=$(printf '%s' "$OUT" | sed -n 's/.*"lk":"\([0-9a-f]\{16\}\)".*/\1/p' | head -n 1)
    if [ -n "$LKP" ]; then lock_sync "$LKP"; [ "$LK_S" = new ] && [ -n "$LK_L" ] && printf '%s' "$LK_L" > "$(lk_note lknew)" 2>/dev/null; fi
  fi
  N=$(printf '%s' "$OUT" | sed -n 's/.*"waiting"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -n 1)
  [ -n "$N" ] || block "Employeflow: your dashboard didn't answer clearly just now. Nothing was checked and it cost nothing; the next check tries again."
  [ "$N" -gt 0 ] && exit 0
  idle "$OUT"
fi
{
  [ -n "$TEAM" ] || exit 0
  [ -r "$KF" ] || exit 0
  KEY=$(head -n 1 "$KF")
  case "$KEY" in efp_*) ;; *) exit 0 ;; esac
  case "$KEY" in *[!A-Za-z0-9_-]*) exit 0 ;; esac
  # ONE SESSION = ONE EMPLOYEE (0.4.0): a folder made by /employeflow:start names its employee; then only that
  # employee's waiting work counts (sent url-encoded by curl, never built by hand)
  EMP=$(sed -n 's/.*"as_employee"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CWD/.employeflow.json" 2>/dev/null | head -n 1)
  if [ "$POST" = 1 ]; then
    # the post office: the employees that have their own session, one name per line (the post office writes the file);
    # no file or no name yet: let the run go ahead, it writes the file
    SF="$HOME/.config/employeflow/seats-$TEAM.txt"
    [ -r "$SF" ] || exit 0
    # once a DAY the run goes ahead anyway, so the post office rewrites the seats file from the app's sessions and a
    # closed or archived employee session stops looking connected (Elliot, 3 Nov: the empty minutes never refresh it).
    # 24 Dec (Malte, job 3: "what the post office costs when nothing is waiting, as close to zero as you can"): it was once an
    # hour, 24 paid turns a day for nothing. A new employee session adds itself (arrive.sh), and every run that does go
    # through (something waiting) refreshes the list anyway, so a day is only the safety net.
    [ -n "$(find "$SF" -mmin +1440 2>/dev/null)" ] && exit 0
    set --
    while IFS= read -r N || [ -n "$N" ]; do [ -n "$N" ] && set -- "$@" --data-urlencode "as_employee=$N"; done < "$SF"
    # no employee session yet (the post office wrote an empty file): nothing to deliver, free; the hourly run looks again
    [ "$#" -gt 0 ] || block "Employeflow post office: no employee sessions yet."
    # 0.6.1 (Malte 3 Nov: "every 15 seconds, and it can't cost anything"): the schedule can't fire more often than once
    # a minute, so within that minute this check looks up to 4 times, 15 seconds apart, and lets the post office run
    # the moment something is waiting. Nothing waiting: still stopped before Claude starts (free). It stops looking
    # after about 45 seconds so the next minute's run is never missed (the hook may run up to 58 seconds).
    EVERY="${EF_POST_EVERY:-15}"; T0=$(date +%s); I=0
    while :; do
      I=$((I + 1))
      OUT=$(printf 'Authorization: Bearer %s\n' "$KEY" | curl -s -m 10 -G -w '\n%{http_code}' -H @- "$@" "$URL?$QS&route=1") || exit 0
      [ "$(printf '%s' "$OUT" | tail -n 1)" = 200 ] || exit 0
      N=$(printf '%s' "$OUT" | sed -n 's/.*"waiting"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -n 1)
      [ -n "$N" ] || exit 0
      [ "$N" -gt 0 ] && exit 0
      [ "$I" -ge 4 ] && break
      [ $(( $(date +%s) - T0 + EVERY )) -le 45 ] || break
      sleep "$EVERY"
    done
    idle "$OUT"
  fi
  [ "$(printf '%s' "$OUT" | tail -n 1)" = 200 ] || exit 0
  N=$(printf '%s' "$OUT" | sed -n 's/.*"waiting"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -n 1)
  [ -n "$N" ] || exit 0
  [ "$N" -gt 0 ] && exit 0
  idle "$OUT"
}
