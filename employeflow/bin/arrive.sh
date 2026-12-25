#!/bin/sh
# arrive.sh (SessionStart hook, 0.31.2 · Malte 15 Dec 2026: "go for the task delivery fix"): when an EMPLOYEE's session
# opens (a new one, or an old one opened again), it asks the portal how much work waits for that employee, and tells
# Claude to pick it up. So work still arrives when the Post office is off.
# It never starts Claude by itself: the line waits in the session until the person's next message, and that message is
# always answered first. Nothing waiting costs nothing.
# Same rules as turn.sh: an employee's session only (folder file or seat map), never the post office, the same count-only
# key: it learns a NUMBER, never a title or a text. Any doubt (no key, no clear answer, the portal is slow): it prints
# nothing and the session opens as always. It always exits 0.
IN=$(cat)
# 0.32.4 (Boss 22 Dec, a tester on Windows: "fail closed"): the proof that the plugin's hooks run on this computer. Every
# session that opens writes today's date here; the post office and the 15-minute check schedule their runs only when it
# exists, because without the hooks nothing stops an empty scheduled run and each one would cost a full turn.
mkdir -p "$HOME/.config/employeflow" 2>/dev/null && date +%Y-%m-%d > "$HOME/.config/employeflow/hooks-ok" 2>/dev/null
URL="${1:-https://employeflow.com/api/mcp}"
W="$(dirname "$0")/who.sh"; [ -r "$W" ] || exit 0
. "$W"   # val, who (TEAM, EMP, KEY), VER
case "$(val source)" in startup|resume) ;; *) exit 0 ;; esac   # not after /clear or a summary: that session is already at work
who || exit 0
case "$EMP" in *\\*) exit 0 ;; esac
# 24 Dec (Malte, job 3): this employee now has a session on this computer: if the team's post office keeps its list here,
# the name goes on it at once (free), so the post office brings their work without waiting for its daily refresh.
# Names only, never a key; only a list that exists (no list = no post office here, and no file is made).
SF="$HOME/.config/employeflow/seats-$TEAM.txt"
# The list keeps its own time, so its daily refresh comes when it would have.
if [ -f "$SF" ] && [ -w "$SF" ] && ! grep -F -x -i -q -- "$EMP" "$SF" 2>/dev/null; then
  T="$SF.t$$"; touch -r "$SF" "$T" 2>/dev/null
  if [ -s "$SF" ] && [ -n "$(tail -c 1 "$SF")" ]; then printf '\n%s\n' "$EMP" >> "$SF"; else printf '%s\n' "$EMP" >> "$SF"; fi
  [ -f "$T" ] && touch -r "$T" "$SF" 2>/dev/null; rm -f "$T"
fi
OUT=$(printf 'Authorization: Bearer %s\n' "$KEY" | curl -s -m 6 -G -w '\n%{http_code}' -H @- --data-urlencode "as_employee=$EMP" --data-urlencode "v=$VER" "$URL?peek=1" 2>/dev/null) || exit 0
[ "$(printf '%s' "$OUT" | tail -n 1)" = 200 ] || exit 0
N=$(printf '%s' "$OUT" | sed -n 's/.*"waiting"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' | head -n 1)
[ -n "$N" ] && [ "$N" -gt 0 ] || exit 0
printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' \
  "Employeflow: this session is $EMP, and $N waiting in the Employeflow portal for $EMP (tasks, messages or questions). When the person writes: answer their message first. Then, in the same turn, say in one line that you are picking up the waiting work, and do it with the same steps as /employeflow:work (team $TEAM, as_employee $EMP). If the person asks you not to, leave it: it keeps waiting in the portal."
exit 0
