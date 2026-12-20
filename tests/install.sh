#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/Art's home"
unset CLAUDE_CONFIG_DIR CODEX_HOME XDG_CONFIG_HOME OPENCODE_CONFIG_DIR PI_CODING_AGENT_DIR
export PATH="$tmp/bin:$PATH"
mkdir -p "$tmp/bin" "$HOME/.claude" "$HOME/.codex"
for app in claude codex opencode pi; do ln -s /usr/bin/true "$tmp/bin/$app"; done
claude=$HOME/.claude/settings.json
codex=$HOME/.codex/hooks.json
plugin=$HOME/.config/opencode/plugins/agent-hooks
extension=$HOME/.pi/agent/extensions/agent-hooks.ts
echo '{"enabledPlugins":{"agentanima":true}}' > "$claude"
echo '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"existing"}]}]}}' > "$codex"
jq -S . "$claude" "$codex" > "$tmp/before"
./install.sh
./install.sh
test -f "$plugin/server.js"
test -f "$extension"
jq -e '.hooks.SessionStart | length == 2' "$codex" >/dev/null
jq -e '.hooks.SessionStart | length == 1' "$claude" >/dev/null
for file in "$claude" "$codex"; do
    cmd=$(jq -r '.hooks.SessionStart[-1].hooks[0].command' "$file")
    env -i PATH="$PATH" TERM_PROGRAM=rex sh -c "$cmd" | grep -q 'Terminal: Rex'
done
./uninstall.sh
./uninstall.sh
test ! -L "$plugin"
test ! -L "$extension"
test ! -L "$HOME/.local/bin/agent-hooks"
jq -S . "$claude" "$codex" | cmp "$tmp/before" -
echo 'invalid' > "$claude"
if ./install.sh 2>/dev/null; then exit 1; fi
grep -qx invalid "$claude"
mkdir "$plugin"
echo '{}' > "$claude"
if ./install.sh >/dev/null 2>&1; then exit 1; fi
test ! -L "$plugin/opencode"
