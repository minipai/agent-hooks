#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
runner=$PWD/bin/agent-hooks
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
case $(uname -s) in
    Darwin) host="Host: macOS, $(uname -m)" ;;
    Linux)
        host="Host: Linux, $(uname -m)"
        if [ -r /etc/os-release ]; then
            host="Host: Linux ($(. /etc/os-release; echo "$NAME")), $(uname -m)"
        fi
        ;;
esac

check() {
    expected="${host:+$host
}$1"
    shift
    actual=$(env -i PATH="$PATH" HOME="$tmp/home" "$@" "$runner" run session-start)
    if [ "$actual" != "$expected" ]; then
        printf 'Expected <%s>, got <%s>\n' "$expected" "$actual" >&2
        exit 1
    fi
}

rex='Terminal: Rex. Run `rex skill show` for terminal operations.
With a shared daemon, `REX_BLOCK` and `rex whoami` may point to another pane. Confirm the target session (-s) or block (-b) before acting.'
herdr='Terminal: Herdr. Run `hc --skill` for terminal operations.'
check "$rex" REX_BLOCK=private
check "$rex" REX_SERVER=private
check "$rex" TERM_PROGRAM=rex
check "$herdr" HC_TERMINAL_ID=private HERDR_ENV=1 REX_SERVER=private
check 'Terminal: legacy Herdr.' HERDR_ENV=1
check 'Terminal: unknown.' HERDR_ENV=0
check 'Terminal: unknown.'
check 'Terminal: kitty.' KITTY_WINDOW_ID=private
check 'Multiplexer: tmux.' TMUX=private
check 'Multiplexer: tmux.' TMUX_PANE=private
check "$rex
Multiplexer: tmux." TERM_PROGRAM=tmux REX_BLOCK=private TMUX=private
check "$herdr
Multiplexer: tmux." HC_TERMINAL_ID=private TMUX_PANE=private
for term in iTerm.app Apple_Terminal ghostty WezTerm vscode; do
    check "Terminal: $term" TERM_PROGRAM="$term"
done

mkdir -p "$tmp/home/.config/agent-hooks" "$tmp/custom dir/agent-hooks"
echo 'Use the local display.' > "$tmp/home/.config/agent-hooks/host.md"
echo 'Use the remote display.' > "$tmp/custom dir/agent-hooks/host.md"
check "Use the local display.
$rex" TERM_PROGRAM=rex
check "Use the remote display.
$rex" XDG_CONFIG_HOME="$tmp/custom dir" TERM_PROGRAM=rex

host=
repo="$tmp/test repo"
hooks="$repo/hooks/session-start"
mkdir -p "$repo/bin" "$hooks"
cp "$runner" "$repo/bin/"
ln -s "$repo/bin/agent-hooks" "$tmp/agent-hooks"
runner="$tmp/agent-hooks"
check ''
echo 'echo ignored' > "$hooks/ignored"
printf '#!/bin/sh\necho third' > "$hooks/30 last"
printf '#!/bin/sh\necho partial\nexit 7' > "$hooks/20-fail"
printf '#!/bin/sh\nprintf first' > "$hooks/10-first"
chmod +x "$hooks"/[123]*
check 'first
third' 2>"$tmp/errors"
grep -q '20-fail.*7' "$tmp/errors"

if "$runner" run unknown 2>/dev/null; then
    echo 'Accepted an unknown event' >&2
    exit 1
fi
echo 'Runner tests passed'
