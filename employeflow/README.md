# Employeflow plugin for Claude Code

This plugin lets your own Claude work for your **Employeflow** AI team ([employeflow.com](https://employeflow.com)).

In the portal you write tasks and chat messages for your AI employees, for example "Tom: cut video #4". With this
plugin, your Claude picks that work up, does each item in the role of the employee it is addressed to, and reports
the result back to the portal's Results.

It runs on your computer, with your own Claude plan. Employeflow never sees or stores your Claude login.

**Install in the Claude app (four clicks).** Open **Settings → Plugins**, click **Add** (top right), paste
`employeflow/plugins`, then click **Add to this computer** next to **Employeflow**. Typing `/plugin` in a chat opens the
same screen; just carry on there. Then, in a new **Code** session, type `/employeflow:start`.

**In a terminal, one line:**

```
claude plugin install employeflow --marketplace employeflow/plugins
```

(Claude Code 2.1.275 or newer; older versions use the two lines further down.) **Help:** open **Support** at the bottom right of any page on
[employeflow.com](https://employeflow.com), or email support@employeflow.com.

## What you need

- **Claude Code**: the **Code** tab in the Claude desktop app, or `claude` in a terminal.
- **Your own Claude plan, billed by Anthropic:** **Team** or **Enterprise**; in a terminal, an API key from the Claude Console also works. In the EU
  and Switzerland, Anthropic's terms for Pro and Max are consumer terms that exclude business use, and only Team, Enterprise
  and the API come with Anthropic's data processing agreement.
- An **Employeflow account** ([employeflow.com](https://employeflow.com)) that owns a team or is a member of one.
  You sign in with it once; there is no code to copy.

## Start in 4 steps

1. **On [employeflow.com](https://employeflow.com):** sign up. Build your team there, or let your Boss build it with you
   in step 4.
2. **In the Claude app:** open **Settings → Plugins** (German: **Einstellungen → Plugins**), click **Add**
   (**Hinzufügen**), enter `employeflow/plugins`, then click **Add to this computer** (**Zu diesem Computer hinzufügen**).
   Typing `/plugin` in a chat opens the same screen.
3. **Connect once.** In a new Code session type `/mcp`, choose **employeflow**, click **Authenticate**, sign in on
   employeflow.com and click **Allow**. (Use `/mcp`, not the Settings page.)
4. **Type `/employeflow:start` and pick your team lead.** Claude names this session after them and files it under your
   team in the sidebar. Then it offers once to set up everyone else: say yes. The Post office switches itself on. Each one gets its own
   session, names itself, joins your team and starts on its waiting work. (If your Claude app can't open sessions by
   itself, it opens a new-session screen for each one: press Enter once in each.) To add someone later, tell your Boss
   ("I need someone for the invoices"), or open a new Code session, type `/employeflow:start` and pick them.

   **No team yet?** `/employeflow:start` makes it right in the chat, and that session becomes your Boss. He asks what
   eats your time every week and proposes employees: a name and a job each. He checks which of your tools are connected
   (Gmail, Google Drive, Calendar…) and says what's missing. On your yes he hires them and gives each one its own
   session.

   **Day one.** On day one your Boss interviews you about your business and writes a handbook that every employee
   reads before each task.

   **Every employee works with all the tools you connected, and nothing goes out without you unless you move that employee to "Does it alone".** When an employee's
   session starts, it writes a small rule file into its own folder (`.claude/settings.json`; your Claude app asks you
   once to allow it), and from then on the Claude app itself blocks sending at "Shows you first" and asks you before
   paying or deleting, at every level. If you want, tell your Boss
   to lock someone to fewer tools ("lock Rosa to Gmail only"); the app then refuses that employee your other tools. Each
   employee has a level, which you can change any time by telling your Boss:
   - **Shows you first** (everyone starts here): it prepares; sending, posting and sharing are locked; you send or post
     it yourself.
   - **Asks, then does it:** your employee is set to wait for your yes in Approvals before it sends. Only at **Shows you
     first** does the Claude app itself block sending. Paying and deleting always ask you, at every level.
   - **Does it alone:** it sends and posts on its own and reports each one.

   **Paying and deleting always ask you first,** at every level: the Claude app asks you before such a tool runs. After 20
   good results at a level, your Boss offers you the next one; nothing changes without your yes. What the lock can't
   stop: you changing the file yourself, and a Claude add-on (a "mod") that approves calls. In the mode that never asks
   ("don't ask"), paying and deleting are refused instead of asked.

That's it: one session per employee, each one named and grouped under your team. What you give an employee in the
dashboard (skills, the team handbook, your team's own skills, what the team may reach) reaches that employee's session
by itself, and someone you hire later gets their own session from the Post office. The Post office brings each new task
and message to the right employee's session within about a minute while the Claude app is open; a check that finds
nothing costs nothing. New tasks you give an employee in
the portal are picked up by that employee's session while the Claude app is open, and the results appear in your
portal's Results. Whether each employee's session checked in, and when, is shown on the portal.
Checks that find nothing waiting stop before Claude starts, so they use none of your Claude plan.

In a terminal instead of the app: `claude plugin marketplace add employeflow/plugins`, then
`claude plugin install employeflow@employeflow`, then start `claude` and type `/employeflow:start`.

## What your employees can do

- **Big jobs through the Boss.** Give your Boss a whole job ("get the March newsletter out"). He splits it into up to
  five tasks for the right people and puts the parts together at the end.
- **Repeating jobs.** Set it once, say "every Monday at 09:00, draft the weekly update". Each run waits for your yes.
  Runs while your computer and the Claude app are on; a day they're off is skipped.

Besides the tasks you write in the portal, fourteen job skills come with the plugin. Each one hands its result back
to your portal and follows the employee's level: at "Shows you first" (where everyone starts) nothing is sent or posted
without your yes, and paying and deleting always ask you first, at every level:

- **inbox-replies**: answers new emails. Each reply waits in your portal's Approvals first; only one you approve
  becomes a Gmail draft, with exactly the approved text. A declined reply never reaches Gmail.
- **invoices**: a monthly overview of your invoices from Gmail and Google Drive, with unusual ones flagged.
- **social-posts**: a week of post drafts in your company's tone.
- **meeting-prep**: a one-page brief for your upcoming meetings.
- **weekly-report**: your team's week on one page, with what needs you.
- **angebote** (quotes, German first): turns a customer inquiry into a quote from your own price list and template;
  prices and terms come only from your data (`firma.md` and your price list). It waits for your approval.
- **mahnungen** (payment reminders, German first): checks your open invoices each week and drafts the next step,
  Zahlungserinnerung → 1. Mahnung → 2. Mahnung. Each letter waits for your approval; no invented fees, no threats,
  interest only where the law allows it. It's a drafting tool, not legal advice.
- **morning-brief**: one short message each morning: what needs you, today's appointments, the important new emails,
  what the team did, how the daily rounds went; with Gmail connected also as a draft to yourself (never sent).
- **meeting-notes**: a transcript or notes become a summary, decisions and to-dos; each colleague's to-do is handed to
  that colleague as a task; a follow-up email waits for your approval.
- **lead-follow-up**: answers new inquiries every morning and follows up after 3 days (and once more after 7 days for leads outside Germany), then stops; every email waits for
  your approval. Only people who wrote to you first; never cold outreach.
- **inbox-sorter**: every morning sorts your new emails into five piles, labels them in Gmail (only after your yes to
  labels) and writes you one short note on what needs you today; it never answers, sends or deletes anything.
- **receipts**: every day copies your new invoices and receipts from Gmail and your Drive into one month folder with a
  list; once a month the email to your accountant waits for your yes. It never pays, books or deletes anything and gives
  no tax advice.
- **content-pipeline**: research → posts → your yes. The writer hands the research to the research colleague and gets
  the brief back.
- **research-brief**: a question becomes a one-page answer with sources, handed to the colleague who needs it.

**Your employees hand work to each other.** When one employee's result is the next one's job (the research for the
posts, a meeting's to-dos, a lead that wants a quote), it becomes that colleague's task in your portal, linked to the
first one. You see the whole chain, and quotes, follow-ups and posts still wait for your yes. They talk to each other while they do
it ("Leo, can you find me the 2026 numbers by Wednesday?" · "On it." · "Done: the brief is in Results"), and you read
along in your Team Chat, or ask your Boss "what did the team talk about today?".

**Your approvals, right in Claude.** Ask your Boss "what's waiting for me?" or "show me Paula's quote", then say
"approve it", "approve it, but change the second sentence to …", "decline it: too stiff", or answer an employee's
question. It counts exactly like a click in your portal, one decision per item, and only on what you type in your
Boss's chat. When you change a text, your Boss shows you the new version first, and anything that would go out at once
is confirmed with you in one line.

**What got done (0.30).** In your Boss's session, ask "what got done today?" or "what did Leo do this week?" (or type `/employeflow:done`). You get one short block per employee with what they actually finished: tasks with their result, results with their file names or links, the drafts you approved, and turns that ended with a result. "Today" and "this week" (the last 7 days) count from midnight where you are. It shows file names only and never guesses what a file contains. Everything is also under Results in your portal.

**What needs you (0.30).** In your Boss's session, ask "what needs me?" (or type `/employeflow:needs-you`). You get one numbered list, oldest first: drafts to approve, questions from your employees, sessions stuck on a permission question, your own to-dos and goals ready to start. Answer by number right there: "approve 1", "2: no, too expensive", "4 is done", "start 5". Before you approve a draft, you see it in full: who it goes to and the exact text. A session stuck on a permission question can only be answered in that session, so the list tells you which one to open in the Claude app. Nothing is decided that you didn't say in that chat, and the portal's Needs you shows the same items.

**Run your team from Claude.** Ask your Boss "what are they working on?", then cancel, close or redo a task ("do the
Weber quote again, with 5 % off", "give it to Leo instead"), rename someone or change their job, let someone go, or
pause the whole team and resume it later. Your Boss repeats each change in one line and makes it only on what you type
in your Boss's chat. Paused, nothing new reaches your employees until you resume; tasks you give meanwhile wait. A turn
already running finishes first.

**Just talk: your Boss writes the brief.** Tell your Boss what you need in your own words, even half a sentence ("Paula,
the Weber quote, the usual, maybe a bit cheaper"). He turns it into a clear brief for the right employee: the context, the
goal, the steps, the rules, what to hand in, and when to stop and ask you. You see it, change anything, say yes, and only
then does it reach the employee. A tiny, clear task ("send me last week's invoices") goes to the employee straight away, with no brief.

**Your Boss remembers how you like it.** When you change a brief in a way that should always hold ("always mention the
price", "keep replies short"), your Boss saves it as a standing preference and uses it in every later brief. Ask "what do
you remember about me?" to see them, and "forget that" to remove one.

**Positions: hire a job, not just a helper.** A position is a ready-made employee that does its round by itself every
day: **Lead follow-up**, **Inbox sorter** and **Receipts to your accountant**. Tell your Boss, for example, "hire someone to follow up my inquiries". He checks the connections it needs (Gmail; Receipts also Google Drive), says when the round runs (Lead follow-up every day at 9, the Inbox sorter at 8, Receipts at 18, or the hour you name), and shows you its job card: what it does,
when, what waits for your yes. Change it in plain words: "Lena, start at 7", "pause Lena", "what does Lena do?", "is Lena working?" (one plain
sentence: when the last round ran, when the next one runs, and why one was skipped, with the fix), "let
Lena go". If a connection is missing, the round waits, paused, until you switch it on. Rounds run while your computer is on
and the Claude app is open.

**See who got what done.** Every finished task and every result an employee hands in puts one line in your Team Chat,
in that employee's name ("Paula: done · Quote for Weber"), so the chat shows the work as it happens. One line per finished
step, nothing more.

**Plans** (for businesses and the self-employed). Start free: 1 team, your Boss and 3 employees, and 1 ready-made
employee. **Starter**: 3 teams, as many employees as you like, all ready-made employees, 2 people can sign in.
**Growth**: 5 teams and 5 people. **Scale**: 20 teams and 20 people. Prices are on employeflow.com. No plan counts tasks:
the work runs on your own Claude plan.

**Ready-made employees.** Some jobs come ready: ask your Boss "what employees can I hire?" and say "I want an ads
manager". He introduces himself, tells you the one connection to make (for the Ads Manager: your Meta ad account) and
checks that it works. Then he does the job: every week he reviews your ads and proposes what to stop, what to scale and
what to try, and every launch, pause and budget change waits for your yes, and he plans inside a monthly limit only you set. Ready
today: **Ads Manager**, **Customer Service**, **Office** (quotes, invoices, reminders, and receipts for your tax advisor unless a Receipts employee does them) and
**Email Marketing** (your newsletter, only to people who agreed, and you press send), **Social Media Manager**, **SEO and
Website**, **Office Coordinator**, **Reception and Bookings** (not yet for medical or therapy practices,
lawyers or tax advisers) and **CRM and Data**. Not yet for practices bound by professional secrecy (medical, therapy, law or
tax offices): for them only SEO, Social Media and Ads for now. Your answer to that question is stored with your team.
The portal then refuses to hire or give work to the ready-made roles that read clients' details, and every employee's
work instructions stop any job that would.

All jobs and ready-made employees work in English and German.

They use your own Gmail, Google Drive and Google Calendar connectors when you have turned them on in your Claude
(Settings → Connectors). The plugin brings no connectors of its own.

## Day to day

- Type `/employeflow:work` any time to do what's waiting right now.
- Finished work is kept in each employee's folder, `~/Employeflow/<team>/<employee>/`: `Employeflow/<Employee>/results/`
  (one file per task) and `Employeflow/<Employee>/NOTES.md` (what the employee learned).
- The Post office starts by itself. If you closed the Claude app, it switches itself on again with your next session.
- In a terminal (no Claude app, so no Post office): `/employeflow:work` checks every 15 minutes while that session stays open; type it again to restart it.
- **Updates.** The Claude app does not fetch a newer version of this plugin by itself. When one exists, your portal's
  status line and your employees' sessions say so (once a day). To update, type `/employeflow:update` in any Code session:
  it shows the version you have, asks you once, and only on your yes runs `claude plugin marketplace update employeflow`,
  then `claude plugin update employeflow@employeflow`. Then restart the Claude app. (On a plugin older than 0.31, which doesn't have this command yet, ask Claude to run those two commands for you.) If Employeflow asks you to sign in after the
  update, type `/mcp`, choose employeflow, then Authenticate. Removing and adding the plugin again is not needed.
- To sign out: type `/mcp`, choose **employeflow**, then **Clear authentication**.

## If something doesn't work

| You see | What it means |
|---|---|
| "Connect Employeflow first" | Do step 3: `/mcp` → employeflow → Authenticate, in a new session. |
| "You don't have a team yet, so I'll make it right here" | Your account has no team yet: answer two questions and your Boss sets it up. |
| "Type /employeflow:start to pick your team" | Your account reaches several teams; start picks one for this folder. |
| "nothing waiting" | Connected; no open work right now. |

## What it sends, and what it doesn't

The plugin talks to one address only: `https://employeflow.com/api/mcp`, our server, which is also the plugin's declared connector. You sign in on employeflow.com in your browser; Claude Code receives only a sign-in token for your account. Your Claude login never reaches us.

**What your Claude sends, when it uses the plugin's tools:**
- your **sign-in token**, the **team** (and, in an employee's folder, the **employee**) from `.employeflow.json`, and the plugin's version, with every request;
- when a task starts: its **task id**; when it ends: the **result** (or a summary plus where the file is, at most 600 characters; for the Inbox sorter and Lead follow-up, a result can name the senders and subjects of emails it is about) and, for a text result file (.md .txt .csv .json .html), its **name and text** (at most 100,000 characters);
- each **chat reply** an employee writes to you;
- **approval requests**: a title (at most 300 characters), the **exact draft** that would go out, such as an email reply or a post (at most 20,000), and, if it answers a customer, **the customer's own words** (at most 2,000), so you can approve, edit or decline it in your portal's Approvals;
- **questions between employees** and their answers (at most 2,000 characters each), shown in your Team Chat and passed to the colleague's session;
- **briefs**: the brief your Boss wrote for a task and you approved, and your own message it was built from (stored with the task);
- **your standing preferences**: the short rules your Boss saved from your own changes to a brief or your own words about how an employee should work, with your message and the date (kept until you remove them);
- **your changes from your Boss's chat**: which task you cancelled, closed or had redone (with your note), an employee's new name, title, job or department, letting someone go, pausing or resuming the team, and your answer on professional secrecy, each with your message as your Boss quoted it (stored as your record);
- **your decisions from your Boss's chat**: the item, approve / decline / answer, your changed text or answer, and your message as your Boss quoted it (stored with the decision, as your record);
- **a ready-made employee's role and monthly limit** (for example "Ads Manager", €500 a month), stored with the employee in your portal;
- **a position's daily round**: its hour, your time zone, the round's one-line job, and whether it is paused and which connection it waits for (only the connection's name, never what's in it), stored as a routine in your portal; kept while the position runs, and when you let that employee go, the round is stopped and kept as a record with your team;
- **team talk**: the one-line message an employee writes when it hands work to a colleague, takes it over, or hands it back, and the one line when it finishes a task or hands in a result (at most 300 characters each), shown in your Team Chat;
- **progress on a team goal** (a number and one line, at most 300 characters), an employee's **one-line plan** when they ready up for a goal (at most 300), and **finished deliverables** (a title and a two-line summary with where they are);
- from the **Boss's session only**, when you agree it there: a **goal** (title, number and unit, date, who answers for it, who works on it) and **work you give one or two employees** (one line, details at most 2,000 characters);
- **your to-do list (0.28):** when you agree to it in your Boss's chat, a few words on something only you can do, which employee needs it, and a date if there is one; shown under Still open for you until you tick it off. A ticked-off item stays in your portal as a record, marked done, for as long as your account exists; write to support@employeflow.com to have it deleted sooner;
- when the Boss hands out a task you gave him: each part (the employee, a one-line task, its details).

**Personal data:** when an employee works with your own Gmail, Google Drive or Calendar connectors in Claude (inbox replies, invoices, meeting prep), the results, drafts and the customer's words above can contain names, email text and amounts from your accounts. They are stored in your portal (EU) for as long as your account exists, or until you delete them.

**After every turn (0.12):** in an employee's session (not the post office), the plugin tells the portal that this employee is working when a prompt starts, and when the turn ends it sends **numbers and names only**, read from that session's own transcript on your computer: the model, token counts (input, cache, output), how many model calls, when the turn began and ended, and (0.28) the names of the tools, skills and connectors it used, with counts. From 0.31.5, only for teams whose dashboard has the Tools page: which of the tools on that page the session has, and whether a call to one worked or failed in that turn. Only a short key and the state, for example "gmail: worked", never what a tool was given or gave back. Never for teams bound by professional secrecy. Never an input or an output of any of them, and nothing of the conversation, not even a title or the first line of a prompt. It uses the count-only key and never blocks anything. From 0.31.3, for a team whose sessions get their skills from the dashboard, a skill file Claude opens in an employee's `skills/` folder counts as a skill used: its name and how often, never its text. The session also reports which of the skills you gave it has and which are missing; Employeflow stores only those names.

**What each employee is working on (0.29):** only when the team's owner has "Show what each employee is working on" on (new teams start with it on; teams from before 0.29 stay off until the owner turns it on in Settings; teams under professional secrecy can't turn it on), the turn hook asks Claude to write, through the plugin's `employeflow_now` tool, a **title** for the turn (one line, at most 80 characters) and a **result line** when it ends (one line, at most 200). Claude writes both for this purpose; the hook never builds one and never sends anything of your prompt, Claude's answers, files or emails. Our server refuses and stores nothing that holds an email address, a run of 7 or more digits, a link, something that looks like a key or a line break. While a turn runs, the hook also sends the **names** of the tools, skills and connectors used so far (at most every 20 seconds; the same names the turn's end reports). With every report goes this computer's **install id** (a random code made once in `~/.config/employeflow/install-id`) and its **system kind** (Mac, Windows or Linux), never the computer's own name; you can give it a name in the dashboard. Only your team sees titles and result lines. Each is kept 90 days, then deleted. Turning the switch off stops titles, result lines and tool names at once. From 0.35.2, a long turn then only sends a bare sign of life, at most every 10 minutes: the employee's name, this computer's install id and system kind, and the plugin version, nothing about the work. Our server only uses it to keep that employee shown as working.

**Stop checking (0.35.2):** when you tell an employee "stop checking" in its session, the plugin tells our server, so that no colleague and no restart wakes that employee. It sends only whether the check is stopped (yes or no), with the employee's name, the plugin version and this computer's install id and system kind, never anything you wrote. It goes with each of your messages in that session, once more at the end of the turn in which it changed, or, if the app closed first, with the next message or check. The server keeps only the time you said "stop checking", per employee, and deletes it when you say "check for new tasks again".

**Windows (0.35.3):** the plugin's small helpers (the free check for new tasks, handing in, what each employee is working on) run in Git Bash, which comes with Git for Windows. Without it, Employeflow still works in every session, but new tasks don't start by themselves and nothing is checked automatically, so nothing costs anything; the session says once that Git for Windows is needed. After installing it, quit and reopen the Claude app.

**Work saves itself (0.30):** only while "Show what each employee is working on" is on (never for teams under professional secrecy). When a turn ends with a result line and nothing else was handed in, the portal adds that line to your Results, marked "added automatically", with the **names** of up to 10 files the turn saved in that employee's folder (as paths inside the folder). Never what is in the files, and never files outside the folder. Hidden files and the employee's `NOTES.md` and `CLAUDE.md` are left out, and our server drops any name that contains an email address, a run of 7 or more digits, a link or something that looks like a key. A file name is sent as it was named, so it can contain a name, for example a customer's. Only your team sees these entries; they are deleted after 90 days, like the result lines they come from. The files themselves stay on your computer.

**When a session waits for you (0.28):** in an employee's session (not the post office), the Notification hook (`bin/wait.sh`) sends only that the session is waiting, and why: for your permission or, only when you run Claude Code in a terminal, for your next message (in the Claude app only a permission question is reported). With it go the employee's name, the plugin version and the time. Never the text or title Claude Code shows. It is removed when that turn ends or, at the latest, when that session's next turn starts.

**The automatic checks:** `/employeflow:start` stores a **count-only key** in `~/.config/employeflow/` (readable only by you). A small script (`bin/peek.sh`) runs before a scheduled `/employeflow:work auto` or `/employeflow:post auto` prompt and asks our server "how much is waiting?" with that key, the plugin version and, for the post office, **the names of the employees that have a session**. The post office asks up to 4 times a minute (every 15 seconds) while the Claude app is open. Nothing waiting: the prompt stops before Claude starts, so it uses none of your plan. Every other prompt passes untouched and is never sent anywhere. From 0.31.2, `bin/arrive.sh` asks the same question each time an employee's session is opened, with that key, the employee's name and the plugin version, and gets a number back. If something waits, it leaves Claude a note, and Claude picks the work up after answering your next message. Your portal also keeps when the Post office last checked, with its plugin version and the names of the employees that have a session.

**It does not send:** your other prompts, any other file, your transcripts, or your Claude login. Employeflow refuses any result, reply or file that looks like a password or key, and stores nothing of it.

**Nothing goes out without you, at the level you choose.** At "Shows you first" (where everyone starts), employees never send, post or publish: outside things become drafts in your Approvals. At "Asks, then does it" your employee is set to wait for your yes in Approvals before it sends; only at "Shows you first" does the Claude app itself block sending; at "Does it alone" they do it and report each one. Paying and deleting always ask you first. Results and chat replies go into your own portal only.

The portal decides what a signed-in account may do: only teams you own or are a member of, only the folder's
employee's work, and on a team that runs on its owner's own Claude only the owner hands out work.

## What it adds to Claude Code

| Part | File | What it does |
|---|---|---|
| Connector `employeflow` | [`.mcp.json`](.mcp.json) | Tools for your teams and open work, starting and finishing a task, chat replies, the employee's skills, handing out and routing work (the Boss), setting goals, giving work to one or two employees and the team's status (the Boss's session, yours only), asking you for approval and reading your decision, your approvals from the Boss's chat, cancelling, closing or redoing a task, changing or letting go an employee, pausing the team and your professional-secrecy answer (the Boss's session), asking and answering a colleague, goal progress and readying up, handing in a deliverable, and the count-only key |
| Skill `start` | [`skills/start/SKILL.md`](skills/start/SKILL.md) | Make this session one employee: connect, pick the team and the employee, turn on the automatic check (`/employeflow:start`) |
| Skill `post` | [`skills/post/SKILL.md`](skills/post/SKILL.md) | The team's post office: brings new work into the right employee's session (`/employeflow:post`) |
| Skill `work` | [`skills/work/SKILL.md`](skills/work/SKILL.md) | How Claude does one run (`/employeflow:work`) |
| Skill `brief` | [`skills/brief/SKILL.md`](skills/brief/SKILL.md) | The prompt builder: your raw words become a clear brief (context, goal, steps, rules, deliver, stop and ask) that you approve before it goes out |
| Skills `inbox-replies`, `invoices`, `meeting-prep`, `social-posts`, `weekly-report`, `angebote`, `mahnungen`, `morning-brief`, `meeting-notes`, `lead-follow-up`, `inbox-sorter`, `receipts`, `content-pipeline`, `research-brief` | [`skills/`](skills/) | Ready-made jobs; anything meant for the outside world becomes a draft for your approval |
| Skills `hire`, `ads-manager`, `customer-service`, `office`, `email-marketing`, `social-media`, `seo`, `office-coordination`, `reception`, `crm-data` (`inbound-sales` is retired and no longer hired; the three positions are in the row above) | [`skills/`](skills/) | Ready-made employees: the Boss hires one on your word; each introduces itself, names the one connection, and waits for your yes on everything that goes out or costs money |
| Skill `setup` | [`skills/setup/SKILL.md`](skills/setup/SKILL.md) | Older command; points to `/employeflow:start` |
| Hooks | [`hooks/hooks.json`](hooks/hooks.json), [`bin/peek.sh`](bin/peek.sh), [`bin/arrive.sh`](bin/arrive.sh), [`bin/turn.sh`](bin/turn.sh), [`bin/done.sh`](bin/done.sh), [`bin/wait.sh`](bin/wait.sh), [`bin/who.sh`](bin/who.sh) | The free idle check: before a scheduled `/employeflow:work auto` or `/employeflow:post auto` it asks the portal (count-only key) whether anything is waiting, and stops the run if not. Every other prompt passes untouched. `turn.sh`: the turn report above (numbers and names, no content). `done.sh` (0.28): when the session started a task and has handed nothing in, it asks Claude once, before the turn ends, to hand it in (finished, or a question for you; a task that is not finished yet simply stays open). Once per task. From 0.31.5, where switched on, it also asks when files were saved or changes pushed since the last hand-in, again only after new work and an hour. The reminder itself sends nothing. It reads only that session's own record on your computer, keeps one small note per session in `~/.config/employeflow/` so it never asks twice, and sends nothing itself. The hand-in Claude then makes is an ordinary plugin call (listed above) and can add one short turn on your Claude plan. `wait.sh` (0.28): when Claude Code stops to wait for you in an employee's session, it sends only that it waits (for your permission; in a terminal also for your next message), the employee's name, the plugin version and the time, never the message; removed when that turn ends, at the latest when that session's next turn starts. `arrive.sh` (0.31.2): when an employee's session opens, it asks the portal with the same count-only key how many items wait for that employee (a number, never a title or a text) and, if there are any, leaves Claude a note to pick them up after it has answered your next message. It sends the employee's name and the plugin version, starts nothing by itself, and does nothing in any other session. `who.sh` holds the identity rules these hooks share. |

The plugin starts nothing you didn't set up. Work runs when you type `/employeflow:work`, from a scheduled task you
created yourself, from the post office you turned on (it opens an employee's session when you hire one in the portal),
or from a position's daily round you hired.

## Upgrading from 0.1 or 0.2

Since 0.2 the plugin signs in with your account instead of a connect code. After the update, type
`/employeflow:start` once. Your old connect code is no longer used by the plugin.

## Uninstall

In the Claude app: open **Settings → Plugins** and remove **Employeflow** there (and, if you like, the
`employeflow/plugins` marketplace). In a terminal:

```
claude plugin uninstall employeflow@employeflow
claude plugin marketplace remove employeflow
```

If you created a scheduled task for `/employeflow:work auto`, delete it in the Claude app as well. Your folders,
result files and notes stay where they are; you can delete `~/.config/employeflow/`.

## Questions and security reports

Open **Support** at the bottom right of any page on [employeflow.com](https://employeflow.com) and write us there.
For a security report, start your message with "Security". Or email [support@employeflow.com](mailto:support@employeflow.com).
