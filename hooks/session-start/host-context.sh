#!/bin/sh
set -e

os=$(uname -s)
case "$os" in
    Darwin) os=macOS ;;
    Linux)
        if [ -r /etc/os-release ]; then
            . /etc/os-release
            os="Linux ($NAME)"
        fi
        ;;
esac
printf 'Host: %s, %s\n' "$os" "$(uname -m)"

config=${XDG_CONFIG_HOME:-$HOME/.config}
if [ -f "$config/agent-hooks/host.md" ]; then
    cat "$config/agent-hooks/host.md"
fi
