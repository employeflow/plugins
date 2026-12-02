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
printf '%s' "$IN" | grep -q '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
CWD=$(val cwd)
[ -n "$CWD" ] && [ -r "$CWD/.employeflow.json" ] && grep -q '"post_office"[[:space:]]*:[[:space:]]*true' "$CWD/.employeflow.json" && exit 0
SID=$(val session_id)
case "$SID" in ""|*[!A-Za-z0-9-]*) exit 0 ;; esac
TP=$(val transcript_path); [ -r "$TP" ] || exit 0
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
[ "$OPEN" = "-" ] && exit 0
case "$OPEN" in *[!A-Za-z0-9_-]*) exit 0 ;; esac
D="$HOME/.config/employeflow"; S="$D/handin-$SID.last"
[ -r "$S" ] && [ "$(head -n 1 "$S")" = "$OPEN" ] && exit 0
mkdir -p "$D" 2>/dev/null; printf '%s\n' "$OPEN" > "$S" 2>/dev/null || exit 0
printf '%s\n' '{"decision":"block","reason":"Employeflow: you started a task in this session and have not handed it in. If it is finished, call employeflow_finish_task with the result. If it needs the owner, call employeflow_ask_approval. If it is not finished yet, just end the turn: the task stays open and the owner sees it as in progress. (Asked once per task.)"}'
exit 0
