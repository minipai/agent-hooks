# agent-hooks

Share session-start instructions across Claude Code, Codex CLI, OpenCode v2 and Pi on Linux. The included hook identifies the terminal and reports tmux independently. It never prints terminal IDs or server addresses. OpenCode's TUI reports the terminal program and presence of terminal signals per session. The shared server reports an unknown terminal until a client identifies itself. For a noninteractive invocation with a private server, use `opencode run --standalone`. Confirm the target before operating on a specific pane.

## Install

Keep this checkout in place. Installation requires a POSIX shell, GNU coreutils and jq.

```sh
./install.sh
agent-hooks run session-start
```

The installer detects clients on PATH and links the runner at `~/.local/bin/agent-hooks`. Claude Code and Codex get a command appended to their user SessionStart arrays. OpenCode and Pi load symlinked adapters that append the result to the system prompt. Existing hooks and plugins such as agentanima stay registered.

Review the new command with `/hooks` in Codex. Start a fresh session in each client. Restart a running plugin host after adapter changes. No terminal skills are installed. If Rex already supplies its own session hook, both can provide terminal context.

Use `git pull` to update the checkout. Review changes before running them since executable hooks run with your user permissions. Run `./install.sh` again after installing another client. Run `./uninstall.sh` before moving or deleting the checkout to remove the registrations and links.

## Add a hook

Place an executable in `hooks/session-start/`. The runner executes files in shell glob order with empty stdin. Print plain text for the model to stdout and diagnostics to stderr. A failed hook's stdout is discarded and the next hook runs. Keep the whole sequence within five seconds.

## Test

```sh
tests/runner.sh
tests/install.sh
node tests/adapters.mjs
```

The adapter test requires all four clients, Node and util-linux `script`. It uses a temporary home and a loopback mock provider. It checks the outbound prompt for Claude Code and Codex, and streams a fixture response to OpenCode and Pi. The isolated Codex invocation skips hook trust only for this test.
