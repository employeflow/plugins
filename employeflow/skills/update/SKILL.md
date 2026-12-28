---
name: update
description: Update the Employeflow plugin / Employeflow-Plugin aktualisieren — the person wants the newest Employeflow plugin, or Employeflow told them a newer one is available ("/employeflow:update", "update Employeflow", "update the plugin", "is my Employeflow up to date?", "Plugin aktualisieren"). Works in any Claude Code session. Shows the installed and the available version, asks once, updates only on a yes, and says to restart the Claude app.
---

# Employeflow: update the plugin

Works in any session, with or without an Employeflow folder. Use the person's language and plain words, no tool names.

## 1. Check (changes nothing)
Run exactly this in the terminal:

```sh
P=$(sed -n 's/.*"installPath"[^"]*"\([^"]*[\\/]employeflow[\\/][\\/]*employeflow[\\/][^"]*\)".*/\1/p' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json" | head -n 1 | sed 's/\\\\/\//g'); sh "$P/bin/update.sh" check
```

It prints the installed version, the available one (as last refreshed) and the `claude` it would use.
- **No path found** (an older install without `bin/update.sh`): say "This copy of the Employeflow plugin is too old for this command." Offer the two commands from step 3's fallback, with the person's yes.

## 2. Ask once
Say in one line: "You have Employeflow X. I can update it to the newest version now (it refreshes the plugin list, then updates). Shall I?"
- **Without a clear yes in this chat:** change nothing.
- **In a scheduled run (`… auto`):** never update. Mention it once at the end.

## 3. Update, only on the yes
Run the same first line with `run` instead of `check`:

```sh
P=$(sed -n 's/.*"installPath"[^"]*"\([^"]*[\\/]employeflow[\\/][\\/]*employeflow[\\/][^"]*\)".*/\1/p' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json" | head -n 1 | sed 's/\\\\/\//g'); sh "$P/bin/update.sh" run
```

Tell the person what it printed, in plain words.
- **"Updated … X → Y":** say they need to quit the Claude app fully and open it again before the new version works.
- **"Already the newest":** say so; nothing else to do.
- **A failure line:** read it to them. Nothing was changed.

**Fallback,** only if step 1 found no `update.sh`, and only on the yes: run `claude plugin marketplace update employeflow`, then `claude plugin update employeflow@employeflow`. If `claude` isn't found, use the Claude app's copy (on a Mac the newest `~/Library/Application Support/Claude/claude-code/*/*/claude.app/Contents/MacOS/claude`). Then say to restart the Claude app.

## 4. After the restart: is Employeflow still signed in?
An update can leave the Employeflow connection signed out in a session. If Employeflow's tools are missing in this session, or answer that you must sign in, say:

> Employeflow needs you to sign in once more: type /mcp, choose employeflow, then Authenticate, and sign in with your Employeflow account.

Don't try other tools or workarounds.
