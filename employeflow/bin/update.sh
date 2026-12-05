#!/bin/sh
# update.sh check|run: Employeflow's own update (0.31, Malte 5 Dec 2026: "/employeflow:work to update doesn't work").
# check: says which Employeflow plugin is installed, which is available, and which `claude` it would use. Changes nothing.
# run:   refreshes the Employeflow marketplace, updates the plugin, says "X -> Y" and asks for an app restart. The
#        /employeflow:update skill runs it ONLY after the person said yes in the chat.
# It sends nothing anywhere except Claude Code's own plugin commands (which fetch from the Employeflow marketplace).
MODE="${1:-check}"
PL="$HOME/.claude/plugins/installed_plugins.json"
MK="$HOME/.claude/plugins/marketplaces/employeflow/.claude-plugin/marketplace.json"
ver_of() { sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)".*/\1/p' "$1" 2>/dev/null | head -n 1; }
# the installed version: the version in installed_plugins.json's employeflow@employeflow entry (its installPath names it)
installed() {
  P=$(sed -n 's/.*"installPath"[^"]*"\([^"]*\/employeflow\/employeflow\/[^"]*\)".*/\1/p' "$PL" 2>/dev/null | head -n 1)
  [ -n "$P" ] && ver_of "$P/.claude-plugin/plugin.json"
}
# Claude Code's own CLI: on PATH, or the copy inside the Claude app (newest first); EF_CLAUDE overrides (tests)
find_claude() {
  if [ -n "$EF_CLAUDE" ]; then printf '%s' "$EF_CLAUDE"; return; fi
  c=$(command -v claude 2>/dev/null); if [ -n "$c" ]; then printf '%s' "$c"; return; fi
  ls -t "$HOME/Library/Application Support/Claude/claude-code"/*/*/claude.app/Contents/MacOS/claude 2>/dev/null | head -n 1
}
CL=$(find_claude); BEFORE=$(installed)
if [ "$MODE" = check ]; then
  echo "installed: ${BEFORE:-unknown}"
  echo "available: $(ver_of "$MK" || true)"
  echo "claude: ${CL:-not found}"
  exit 0
fi
[ "$MODE" = run ] || { echo "usage: update.sh check|run"; exit 2; }
[ -n "$CL" ] || { echo "Claude Code's command line was not found on this computer, so nothing was changed. Write to support@employeflow.com and we'll help you update."; exit 3; }
"$CL" plugin marketplace update employeflow >/dev/null 2>&1 || { echo "The Employeflow plugin list could not be refreshed (no connection?). Nothing was changed; try again in a minute."; exit 4; }
AVAIL=$(ver_of "$MK")
"$CL" plugin update employeflow@employeflow >/dev/null 2>&1 || { echo "The update did not go through; your plugin is unchanged. Installed: ${BEFORE:-unknown}, available: ${AVAIL:-unknown}."; exit 5; }
AFTER=$(installed)
if [ -n "$AFTER" ] && [ "$AFTER" = "$BEFORE" ]; then echo "Already the newest Employeflow plugin: $AFTER. Nothing to do."; exit 0; fi
echo "Updated the Employeflow plugin: ${BEFORE:-unknown} -> ${AFTER:-$AVAIL}. Restart the Claude app now (quit it fully, then open it again)."
