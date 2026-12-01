#!/bin/sh
# wait.sh (Notification hook, 0.28 §1e, Malte 1 Dec 2026: "How are the goals, results, needs you … going to be always
# shown?"): when Claude Code stops in an EMPLOYEE's session to wait for the owner (a permission question, or waiting for
# their next message), it tells the portal ONLY that: event=waiting, which of the two (permission | idle), the employee
# and the plugin version. The portal shows "<employee> is waiting for you in their session" under Needs you until that
# session's next turn starts (turn.sh start clears it).
# It NEVER reads the notification's message or title into what it sends (Watson 97d1f466); an unknown kind of
# notification sends nothing at all, so the owner is never told something is waiting when it is not.
# Same rules as turn.sh: an employee's session only (folder file or the 0.28 seat map), never the post office, the same
# count-only key. It never blocks anything: it always exits 0 and prints nothing.
IN=$(cat)
URL="${1:-https://employeflow.com/api/mcp}"
W="$(dirname "$0")/who.sh"; [ -r "$W" ] || exit 0
. "$W"   # val, who (TEAM, EMP, KEY), VER, send
who || exit 0
case "$(val notification_type)" in
  permission_prompt) KIND=permission ;;
  idle_prompt) KIND=idle ;;
  *) exit 0 ;;
esac
send --data-urlencode "event=waiting" --data-urlencode "kind=$KIND"
exit 0
