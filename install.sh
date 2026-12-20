#!/bin/sh
set -eu
cd "$(dirname "$0")"
root=$(pwd -P)
cli=$HOME/.local/bin/agent-hooks
command="$(jq -nr --arg cli "$cli" '$cli | @sh') run session-start"
mode=${1:-install}

main() {
    case "$mode" in
        install|remove) ;;
        *) echo "Usage: ./install.sh [remove]" >&2; exit 2 ;;
    esac
    if [ "$mode" = install ]; then
        link "$root/bin/agent-hooks" "$cli"
    fi
    if enabled claude; then
        register "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json"
    fi
    if enabled codex; then
        register "${CODEX_HOME:-$HOME/.codex}/hooks.json"
    fi
    if enabled opencode; then
        link "$root/adapters/opencode" "${OPENCODE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode}/plugins/agent-hooks"
    fi
    if enabled pi; then
        link "$root/adapters/pi.ts" "${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}/extensions/agent-hooks.ts"
    fi
    if [ "$mode" = remove ]; then
        link "$root/bin/agent-hooks" "$cli"
    fi
}

enabled() {
    [ "$mode" = remove ] || command -v "$1" >/dev/null
}

link() {
    if [ "$(readlink "$2" || true)" = "$1" ]; then
        if [ "$mode" = remove ]; then unlink "$2"; fi
    elif [ "$mode" = install ]; then
        mkdir -p "$(dirname "$2")"
        if [ -e "$2" ] || [ -L "$2" ]; then
            echo "Cannot install over existing path: $2" >&2
            exit 1
        fi
        ln -s "$1" "$2"
    fi
}

register() {
    file=$1
    if [ -L "$file" ]; then file=$(realpath "$file"); fi
    if [ ! -f "$file" ]; then
        [ "$mode" = install ] || return 0
        mkdir -p "$(dirname "$file")"
        (umask 077; set -C; echo '{}' > "$file")
    fi
    tmp=$(mktemp "$file.XXXXXX")
    trap 'unlink "$tmp"' EXIT
    jq -s --arg mode "$mode" --arg cmd "$command" '
        if length != 1 or (.[0] | type) != "object" then error("expected one settings object") else .[0] end
        | def ours: .type == "command" and .command == $cmd;
        def registered: any(.hooks.SessionStart[]?.hooks[]?; ours);
        if $mode == "install" and (registered | not) then
            .hooks.SessionStart += [{hooks: [{type: "command", command: $cmd, timeout: 5}]}]
        elif $mode == "remove" and registered then
            .hooks.SessionStart |= map(
                if any(.hooks[]?; ours) then
                    .hooks |= map(select(ours | not)) | select(.hooks != [])
                else . end)
            | if .hooks.SessionStart == [] then del(.hooks.SessionStart) else . end
            | if .hooks == {} then del(.hooks) else . end
        else empty end
    ' "$file" > "$tmp"
    if [ ! -s "$tmp" ]; then
        unlink "$tmp"
        trap - EXIT
        return
    fi
    case $(uname -s) in
        Darwin) permissions=$(stat -f %Lp "$file") ;;
        Linux) permissions=$(stat -c %a "$file") ;;
    esac
    chmod "$permissions" "$tmp"
    mv "$tmp" "$file"
    trap - EXIT
    printf '%s %s\n' "$mode" "$file"
}

main
