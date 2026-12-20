#!/bin/sh

if [ "$AGENT_HOOKS_SHARED_SERVER" = 1 ]; then
    echo 'Terminal: unknown. OpenCode is using a shared server. Its environment and running terminals do not identify the client.'
    exit 0
fi

if [ -n "$HC_TERMINAL_ID" ]; then
    echo 'Terminal: Herdr. Run `hc --skill` for terminal operations.'
elif [ "$HERDR_ENV" = 1 ]; then
    echo 'Terminal: legacy Herdr.'
elif [ "$TERM_PROGRAM" = rex ] || [ -n "$REX_BLOCK$REX_SERVER" ]; then
    echo 'Terminal: Rex. Run `rex skill show` for terminal operations.'
    echo 'With a shared daemon, `REX_BLOCK` and `rex whoami` may point to another pane. Confirm the target and pass `-s` or `-b` explicitly before acting.'
elif [ -n "$KITTY_WINDOW_ID" ]; then
    echo 'Terminal: kitty.'
elif [ -n "$TERM_PROGRAM" ]; then
    printf 'Terminal: %s\n' "$TERM_PROGRAM"
elif [ -z "$TMUX$TMUX_PANE" ]; then
    echo 'Terminal: unknown.'
fi

if [ -n "$TMUX$TMUX_PANE" ]; then
    echo 'Multiplexer: tmux.'
fi
