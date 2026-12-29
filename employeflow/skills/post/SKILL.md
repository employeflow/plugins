---
name: post
description: The team's post office — brings every new task, chat message and colleague question from the user's Employeflow portal into the right employee's own session in the Claude app. Use when a scheduled prompt runs "/employeflow:post auto", when the user types "/employeflow:post", or when /employeflow:start sets up the post office.
---

# Employeflow: the team's post office

This session is the post office of one Employeflow team. It never does anyone's work. Every 15 seconds (four looks
within each minute's run) it looks for what is new in the portal for each employee who has their own session, and
puts it into that session as a message,
so the employee's session lights up (the gray dot) and does it right away.

Keep it short: the user rarely reads this session. Never repeat a key, token or file content.

## Retired (0.35.1)
From plugin 0.35.1 every employee's session checks for its own new work (Malte 26 Dec 2026), so the post office has
nothing more to do: it never brings anything again (the portal gives it nothing, so its free check stops every run).
When this skill runs (typed, or a scheduled `/employeflow:post auto` that got through):
1. Delete this session's `/employeflow:post auto` jobs (`CronList`, `CronDelete`).
2. Say once, in the person's language: "The post office isn't needed any more: each employee now checks for their own
   new tasks. You can archive this session."
3. Stop. Do nothing else from this skill, and never start, message or rename another session.

The rest of this page is how the post office worked until 0.35.0, kept for reference only. Never follow it.

## One run
(`/employeflow:post auto` is the same run, started by the schedule. When nothing is new, the plugin stops that run
before Claude starts, so it costs nothing; once a day it lets one run through anyway, so step 2 refreshes who has a
session. A new employee session adds itself to the list when it opens.)
0. **Only where the free check runs** (0.32.4). In a run the schedule started (`/employeflow:post auto`): if the file
   `~/.config/employeflow/hooks-ok` does not exist, the plugin's hooks don't run on this computer (often Windows
   without Git for Windows), so nothing stops an empty run and every minute would cost a full turn. Delete every
   `/employeflow:post auto` job in this session with `CronList` and `CronDelete`, say "Automatic delivery is off on
   this computer: its free check can't run here.", and stop. Do nothing else.
1. Read `.employeflow.json` in the current folder: `team`, `team_name`, and `"post_office": true`. If it is missing,
   say "This session isn't a team's post office." and stop.
2. **Who has a session.** Call `employeflow_my_teams` and take this team's employees. Call the app's `list_sessions`
   tool with `group` = the team name. An employee whose name is exactly the title of one of those sessions (not
   archived) has a session; remember that session's id. Compare without upper and lower case, an emoji in front and
   anything after a dash or a " · ": "👑 BOSS — Our team" is Boss, "Lena · Inbox" is Lena. Two that fit: take the one used last, never a side chat. Write
   the employees' names as the team spells them, one per line, to
   `~/.config/employeflow/seats-<team_id>.txt` (replace the file; only names, nothing else). No employee has a
   session: write an empty file, say "No employee sessions yet: open a new Code session and type /employeflow:start."
   and stop.
3. **What's new.** Call `employeflow_route` with `team`, `employees` = those names and `plugin_version: "0.36.2"`. If
   it answers that you must sign in, say "Employeflow isn't signed in: type /mcp, choose employeflow, then
   Authenticate." and stop.
4. **Deliver.** For each employee in its `deliveries`, send ONE message to that employee's session with the app's
   `send_message` tool (`session_id` from step 2). The message:
   "New from your Employeflow portal for <employee>:" then one line per item, as given: a task as
   "task #<id>: <text>", a chat message as "message from <from>: <text>", a colleague question as
   "question from <from>: <text>", a skills change as "skills: <text>", the owner's decision as "decision: <text>", a colleague's answer as "answer from <from>: <text>", a goal to get ready for as "goal: <text>", a goal that started as "goal started: <text>". End it with: "Do it now: same steps as
   /employeflow:work (this session is <employee>)."
   If a send fails, note it: that item comes again in 30 minutes by itself (at most three times; then it waits in the
   portal, the employee's own session finds it when it opens, and the owner can start it again).
4b. **A new hire** (an item of kind `hire`): the owner hired this employee in the portal and they have no session yet.
   If a session with their name is in the team's group after all (step 2, the same comparison), skip it. Otherwise set them
   up, like the team lead's /employeflow:start does: make their folder `~/Employeflow/<team>/<employee>/` (the same
   folder rules as in the `start` skill) and write its `.employeflow.json` with full paths: `{ "team": "<team_id>",
   "team_name": "<team>", "as_employee": "<name>", "post_office_ready": true }`. Then start the session with the app's
   `start_session` tool: `initiation` "user_asked", `context` "fresh", `use_worktree` false, `cwd` = that folder,
   `title` = the employee's name · their job (for example "Lena · Inbox"), `prompt` `/employeflow:start auto`, and as `background`: "Employeflow: this session
   is <name> on the team <team>, hired by the owner in the portal and set up by the team's post office. Its folder's
   .employeflow.json says who it is." If the app has no `start_session` tool, say one line instead: "<name> was hired:
   open a new Code session in ~/Employeflow/<team>/<name> and type /employeflow:start." Don't add them to the seats
   file yourself: step 2 finds their session on the next run.
5. **Keep the minute check running.** Only when this run is `/employeflow:post` (typed, or sent by an employee's
   session that switched the post office on again; not `/employeflow:post auto`): look with `CronList` for a job with
   the prompt `/employeflow:post auto` in this session. If there is none (the app was quit), create it as in "Setting
   it up", without asking.
5b. **Renew the minute check once a day.** Only in a run the schedule started (`/employeflow:post auto`): the app ends
   every repeating job after 7 days, so this run replaces it long before. Read
   `~/.config/employeflow/post-renewed-<team_id>` (one date). If it is missing or not today's date: look with `CronList`
   for the jobs with the prompt `/employeflow:post auto` in this session, create the new one first as in "Setting it
   up" (`CronCreate`, the same prompt and cron, no question: the owner already said yes), and only when that worked
   delete the old ones with `CronDelete` and write today's date (YYYY-MM-DD) into the file. If creating fails, keep the
   old job, write nothing and say nothing: the next run tries again. Exactly one such job is left at the end.
6. End with one line: who got what ("Lena 2, Tom 1"), or "Nothing new."

## Setting it up (switched on by itself)
- The folder is `~/Employeflow/<team>/Post office/` with `.employeflow.json`
  `{ "team": "<team_id>", "team_name": "<team>", "post_office": true }`. The session is named "Post office" and
  sits in the team's group.
- **Only where the free check runs** (0.32.4, fail closed): schedule anything only if `~/.config/employeflow/hooks-ok`
  exists (the plugin writes it whenever a session opens, so it proves its hooks run on this computer). If it is
  missing, schedule nothing and say one line: "Automatic delivery is off on this computer: its free check can't run
  here. New work arrives when you tell an employee “check for new work”." On Windows that usually means Git for
  Windows is missing; with it installed and the Claude app restarted, the next run switches delivery on.
- Never ask (0.32.1, Malte 19 Dec 2026: the post office switches itself on; the owner never sets it up): schedule it in
  this session with `CronCreate`, prompt `/employeflow:post auto`, cron `* * * * *`, recurring, and write today's date
  (YYYY-MM-DD) to `~/.config/employeflow/post-renewed-<team_id>`. It renews itself every day (step 5b); after the
  Claude app was closed, the first employee session that works switches it on again (the start skill's "Switching the
  post office on"). Never use the app's scheduled tasks (they open a new session for every run).

## Never
- Never do a task, answer a message or hand out work yourself: only deliver.
- Never send to a session that is not one of this team's employee sessions found in step 2.
- Never start a session except for a new hire the portal names in step 4b, and never more than one per hire.
- Never change, rename, move or archive another session.
- Never write a key or token anywhere; the seats file holds names only, the renewed file one date.
- Never write outside `~/Employeflow/` and `~/.config/employeflow/`.
