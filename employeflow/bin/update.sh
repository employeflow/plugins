#!/bin/sh
# update.sh check|run: Employeflow's own update (0.31, Malte 5 Dec 2026: "/employeflow:work to update doesn't work").
# check: says which Employeflow plugin is installed, which is available, and which `claude` it would use. Changes nothing.
# run:   refreshes the Employeflow marketplace, updates the plugin, says "X -> Y" and asks for an app restart. The
#        /employeflow:update skill runs it ONLY after the person said yes in the chat.
# It sends nothing anywhere except Claude Code's own plugin commands (which fetch from the Employeflow marketplace).
MODE="${1:-check}"
# 0.35.3: Claude Code's own folder (CLAUDE_CONFIG_DIR when set); on Windows the paths in its files read C:\\Users\\...
CD="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
PL="$CD/plugins/installed_plugins.json"
MK="$CD/plugins/marketplaces/employeflow/.claude-plugin/marketplace.json"
# 0.32.4 (Boss 22 Dec: a tester installed from the downloaded zip, without git): then the app's record of our plugin list
# is a plain FOLDER on this computer, and "marketplace update" only re-reads that folder, which never changes, so the old
# version said "Already the newest". For such a folder we first download the same list as a zip into it (curl and an
# unpacker, see unpack(); no git), then update as always. The sign-in, the team folders and ~/.config/employeflow are never touched.
KM="$CD/plugins/known_marketplaces.json"
ZIP_URL="${EF_ZIP:-https://github.com/employeflow/plugins/archive/refs/heads/main.zip}"
dir_source() {
  awk '/"employeflow"[[:space:]]*:/{e=1} e&&/"source"[[:space:]]*:[[:space:]]*"directory"/{d=1}
       e&&d&&/"path"[[:space:]]*:/{sub(/.*"path"[[:space:]]*:[[:space:]]*"/,""); sub(/".*/,""); print; exit}
       e&&/"installLocation"/{exit}' "$KM" 2>/dev/null | sed 's/\\\\/\//g'
}
# the list's OWN name is its first "name" (a plugin inside any list may be called employeflow too)
is_ours() { [ "$(grep -m 1 -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$1/.claude-plugin/marketplace.json" 2>/dev/null | sed 's/.*"\([^"]*\)"$/\1/')" = employeflow ]; }
# a path as Windows programs need it (C:\\...) when cygpath is there (Git for Windows), else unchanged
winp() { if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1" 2>/dev/null || printf '%s' "$1"; else printf '%s' "$1"; fi; }
# unpack ZIP DIR (0.35.3, Elliot's Windows run 1, 28 Dec: Git for Windows has no unzip): unzip when there is one, else
# Windows' own tar.exe (System32, reads zips), else a tar that reads zips (bsdtar), else PowerShell's Expand-Archive.
# EF_SYSROOT overrides the Windows folder (tests).
# Each way only counts when a folder really came out (Elliot's Windows run 2: a way that answers "done" but unpacks
# nothing must not end in "no connection?").
unpack() {
  got() { ls -d "$2"/*/ >/dev/null 2>&1; }
  if command -v unzip >/dev/null 2>&1; then unzip -q "$1" -d "$2" >/dev/null 2>&1 && got "$@" && return 0; fi
  mkdir -p "$2" || return 1
  R="${EF_SYSROOT:-${SYSTEMROOT:-$SystemRoot}}"
  if [ -n "$R" ]; then
    command -v cygpath >/dev/null 2>&1 && R=$(cygpath -u "$R" 2>/dev/null || printf '%s' "$R")
    [ -x "$R/System32/tar.exe" ] && "$R/System32/tar.exe" -xf "$(winp "$1")" -C "$(winp "$2")" >/dev/null 2>&1 && got "$@" && return 0
  fi
  tar --version 2>/dev/null | grep -q bsdtar && tar -xf "$1" -C "$2" >/dev/null 2>&1 && got "$@" && return 0
  for p in powershell.exe pwsh.exe pwsh; do
    command -v "$p" >/dev/null 2>&1 || continue
    Z=$(winp "$1" | sed "s/'/''/g"); O=$(winp "$2" | sed "s/'/''/g")
    "$p" -NoProfile -NonInteractive -Command "\$ErrorActionPreference='Stop'; Expand-Archive -LiteralPath '$Z' -DestinationPath '$O' -Force" >/dev/null 2>&1 && got "$@" && return 0
  done
  return 1
}
# 0 = refreshed · 1 = not downloaded (or our folder isn't our list) · 3 = downloaded but nothing here could unpack it ·
# 5 = unpacked, but it isn't Employeflow's list or couldn't be put in place
refresh_dir() {
  D="$1"; is_ours "$D" || return 1          # only a folder that really is our plugin list
  T=$(mktemp -d 2>/dev/null) || return 1
  curl -fsSL -m 90 "$ZIP_URL" -o "$T/ef.zip" || { rm -rf "$T"; return 1; }
  unpack "$T/ef.zip" "$T/x" || { rm -rf "$T"; return 3; }
  N=$(ls -d "$T/x"/*/ 2>/dev/null | head -n 1); N="${N%/}"
  if [ -n "$N" ] && is_ours "$N" && cp -R "$N" "$D.new.$$" && mv "$D" "$D.old.$$"; then
    if mv "$D.new.$$" "$D"; then rm -rf "$D.old.$$" "$T"; return 0; fi
    mv "$D.old.$$" "$D"                     # put the old folder back: nothing changed
  fi
  rm -rf "$T" "$D.new.$$"; return 5
}
DIR=$(dir_source); [ -n "$DIR" ] && MK="$DIR/.claude-plugin/marketplace.json"
ver_of() { sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)".*/\1/p' "$1" 2>/dev/null | head -n 1; }
# the installed version: the version in installed_plugins.json's employeflow@employeflow entry (its installPath names it)
installed() {
  P=$(sed -n 's/.*"installPath"[^"]*"\([^"]*[\\/]employeflow[\\/][\\/]*employeflow[\\/][^"]*\)".*/\1/p' "$PL" 2>/dev/null | head -n 1 | sed 's/\\\\/\//g')
  [ -n "$P" ] && ver_of "$P/.claude-plugin/plugin.json"
}
# Claude Code's own CLI: on PATH, or the copy inside the Claude app (newest first); EF_CLAUDE overrides (tests)
find_claude() {
  if [ -n "$EF_CLAUDE" ]; then printf '%s' "$EF_CLAUDE"; return; fi
  # the Claude Code program running this very session (Claude Code tells its child processes; also the copy inside the
  # Claude app, on Mac and Windows; Git Bash gets a C:\... path, cygpath makes it /c/...) (28 Dec)
  if [ -n "$CLAUDE_CODE_EXECPATH" ]; then
    c=$CLAUDE_CODE_EXECPATH; command -v cygpath >/dev/null 2>&1 && c=$(cygpath -u "$c" 2>/dev/null || printf '%s' "$c")
    [ -x "$c" ] && { printf '%s' "$c"; return; }
  fi
  c=$(command -v claude 2>/dev/null); if [ -n "$c" ]; then printf '%s' "$c"; return; fi
  # Claude Code's own installer (Mac and Windows) puts it here, also when the app was opened before PATH knew it (28 Dec)
  for c in "$HOME/.local/bin/claude" "$HOME/.local/bin/claude.exe"; do [ -x "$c" ] && { printf '%s' "$c"; return; }; done
  ls -t "$HOME/Library/Application Support/Claude/claude-code"/*/*/claude.app/Contents/MacOS/claude 2>/dev/null | head -n 1
}
CL=$(find_claude); BEFORE=$(installed)
if [ "$MODE" = check ]; then
  echo "installed: ${BEFORE:-unknown}"
  echo "available: $(ver_of "$MK" || true)"
  echo "claude: ${CL:-not found}"
  # how the plugin list was added (no content): a folder (zip install, refreshed by download) or Claude Code's own copy
  if [ -n "$DIR" ]; then echo "list: folder (zip install)"; elif [ -f "$KM" ]; then echo "list: kept by Claude Code"; else echo "list: unknown"; fi
  exit 0
fi
[ "$MODE" = run ] || { echo "usage: update.sh check|run"; exit 2; }
[ -n "$CL" ] || { echo "Claude Code's command line was not found on this computer, so nothing was changed. Install it once with Claude Code's own installer (code.claude.com/docs, Set up), then ask again. Or write to support@employeflow.com and we'll help you update."; exit 3; }
if [ -n "$DIR" ]; then
  refresh_dir "$DIR"; rc=$?
  [ "$rc" = 3 ] && { echo "The newest Employeflow plugin was downloaded, but this computer has no program to unpack it (unzip, tar or PowerShell). Nothing was changed. Write to support@employeflow.com and we'll help you update."; exit 6; }
  [ "$rc" = 5 ] && { echo "The downloaded plugin list could not be put in place (it isn't Employeflow's, or a file was in use). Nothing was changed; try again in a minute, or write to support@employeflow.com."; exit 4; }
  [ "$rc" = 0 ] || { echo "The newest Employeflow plugin could not be downloaded (no connection?). Nothing was changed; try again in a minute."; exit 4; }
fi
"$CL" plugin marketplace update employeflow >/dev/null 2>&1 || { echo "The Employeflow plugin list could not be refreshed (no connection?). Nothing was changed; try again in a minute."; exit 4; }
AVAIL=$(ver_of "$MK")
"$CL" plugin update employeflow@employeflow >/dev/null 2>&1 || { echo "The update did not go through; your plugin is unchanged. Installed: ${BEFORE:-unknown}, available: ${AVAIL:-unknown}."; exit 5; }
AFTER=$(installed)
if [ -n "$AFTER" ] && [ "$AFTER" = "$BEFORE" ]; then echo "Already the newest Employeflow plugin: $AFTER. Nothing to do."; exit 0; fi
echo "Updated the Employeflow plugin: ${BEFORE:-unknown} -> ${AFTER:-$AVAIL}. Restart the Claude app now (quit it fully, then open it again)."
