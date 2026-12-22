#!/bin/sh
# update.sh check|run: Employeflow's own update (0.31, Malte 5 Dec 2026: "/employeflow:work to update doesn't work").
# check: says which Employeflow plugin is installed, which is available, and which `claude` it would use. Changes nothing.
# run:   refreshes the Employeflow marketplace, updates the plugin, says "X -> Y" and asks for an app restart. The
#        /employeflow:update skill runs it ONLY after the person said yes in the chat.
# It sends nothing anywhere except Claude Code's own plugin commands (which fetch from the Employeflow marketplace).
MODE="${1:-check}"
PL="$HOME/.claude/plugins/installed_plugins.json"
MK="$HOME/.claude/plugins/marketplaces/employeflow/.claude-plugin/marketplace.json"
# 0.32.4 (Boss 22 Dec: a tester installed from the downloaded zip, without git): then the app's record of our plugin list
# is a plain FOLDER on this computer, and "marketplace update" only re-reads that folder, which never changes, so the old
# version said "Already the newest". For such a folder we first download the same list as a zip into it (curl and unzip,
# no git), then update as always. The sign-in, the team folders and ~/.config/employeflow are never touched.
KM="$HOME/.claude/plugins/known_marketplaces.json"
ZIP_URL="${EF_ZIP:-https://github.com/employeflow/plugins/archive/refs/heads/main.zip}"
dir_source() {
  awk '/"employeflow"[[:space:]]*:/{e=1} e&&/"source"[[:space:]]*:[[:space:]]*"directory"/{d=1}
       e&&d&&/"path"[[:space:]]*:/{sub(/.*"path"[[:space:]]*:[[:space:]]*"/,""); sub(/".*/,""); print; exit}
       e&&/"installLocation"/{exit}' "$KM" 2>/dev/null | sed 's/\\\\/\//g'
}
# the list's OWN name is its first "name" (a plugin inside any list may be called employeflow too)
is_ours() { [ "$(grep -m 1 -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$1/.claude-plugin/marketplace.json" 2>/dev/null | sed 's/.*"\([^"]*\)"$/\1/')" = employeflow ]; }
refresh_dir() {
  D="$1"; is_ours "$D" || return 1          # only a folder that really is our plugin list
  T=$(mktemp -d 2>/dev/null) || return 1
  if curl -fsSL -m 90 "$ZIP_URL" -o "$T/ef.zip" && unzip -q "$T/ef.zip" -d "$T/x"; then
    N=$(ls -d "$T/x"/*/ 2>/dev/null | head -n 1); N="${N%/}"
    if [ -n "$N" ] && is_ours "$N" && cp -R "$N" "$D.new.$$" && mv "$D" "$D.old.$$"; then
      if mv "$D.new.$$" "$D"; then rm -rf "$D.old.$$" "$T"; return 0; fi
      mv "$D.old.$$" "$D"                   # put the old folder back: nothing changed
    fi
  fi
  rm -rf "$T" "$D.new.$$"; return 1
}
DIR=$(dir_source); [ -n "$DIR" ] && MK="$DIR/.claude-plugin/marketplace.json"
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
if [ -n "$DIR" ]; then
  refresh_dir "$DIR" || { echo "The newest Employeflow plugin could not be downloaded (no connection?). Nothing was changed; try again in a minute."; exit 4; }
fi
"$CL" plugin marketplace update employeflow >/dev/null 2>&1 || { echo "The Employeflow plugin list could not be refreshed (no connection?). Nothing was changed; try again in a minute."; exit 4; }
AVAIL=$(ver_of "$MK")
"$CL" plugin update employeflow@employeflow >/dev/null 2>&1 || { echo "The update did not go through; your plugin is unchanged. Installed: ${BEFORE:-unknown}, available: ${AVAIL:-unknown}."; exit 5; }
AFTER=$(installed)
if [ -n "$AFTER" ] && [ "$AFTER" = "$BEFORE" ]; then echo "Already the newest Employeflow plugin: $AFTER. Nothing to do."; exit 0; fi
echo "Updated the Employeflow plugin: ${BEFORE:-unknown} -> ${AFTER:-$AVAIL}. Restart the Claude app now (quit it fully, then open it again)."
