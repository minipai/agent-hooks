# agent-hooks

**Give Claude Code, Codex CLI, OpenCode and Pi the same startup instructions, wherever you open them.**

If you switch between Rex and Herdr, “open a new tab” means something different in each session. A hardcoded rule in `AGENTS.md` can send your agent to the wrong terminal.

The included hook identifies the terminal when a session starts and tells the agent where to find its commands.

| Where you start the session | What the agent receives |
| --- | --- |
| Rex | Terminal: Rex. Run `rex skill show` for terminal operations. |
| Herdr | Terminal: Herdr. Run `hc --skill` for terminal operations. |
| Ghostty | Terminal: ghostty |
| Rex with tmux | The Rex instruction plus `Multiplexer: tmux.` |

You can also [add your own hooks](#add-your-own-hook). Write a script once and every connected client picks it up in new sessions.

## Install

You'll need Linux, Git, a POSIX shell, GNU coreutils and `jq`. On Debian or Ubuntu, run `sudo apt install git coreutils jq` if needed.

```sh
git clone https://github.com/minipai/agent-hooks.git
cd agent-hooks
./install.sh
```

Run the installer as your usual user. It detects `claude`, `codex`, `opencode` (v2) and `pi` on your `PATH` and adds the hook alongside your existing hooks and plugins. **Keep the checkout in place** because the installer links directly to it.

- **Codex** — Open `/hooks` and approve the new `agent-hooks run session-start` command.
- **OpenCode and Pi** — Restart the client if it was already running.
- **All clients** — Start a fresh session.

## Check the result

Preview the instructions from your current shell.

```sh
~/.local/bin/agent-hooks run session-start
```

Then ask the agent in a new session, *“Which terminal does your startup context identify? Answer from context only.”*

The hook identifies the terminal type without sharing pane IDs or server addresses. If OpenCode's shared server can't identify the client, it reports `unknown` to avoid guessing. For noninteractive use, try `opencode run --standalone "your prompt"`.

## Add your own hook

Want every agent to know which Git branch you're on? Run this from the checkout to add a script that reports the branch in the runner's working directory.

```sh
cat > hooks/session-start/git-branch.sh <<'HOOK'
#!/bin/sh
branch=$(git branch --show-current 2>/dev/null) || exit 0
if [ -n "$branch" ]; then
    printf 'Git branch: %s\n' "$branch"
fi
HOOK
chmod +x hooks/session-start/git-branch.sh
./bin/agent-hooks run session-start
```

The next session picks it up automatically. On a shared server, the runner's working directory can differ from your project directory.

Each executable in [hooks/session-start](hooks/session-start) runs in filename order. Print instructions to stdout and diagnostics to stderr. Keep secrets out of stdout and the whole sequence under five seconds.

## Update or uninstall

Run these commands from the checkout.

| Task | Command |
| --- | --- |
| Update hooks | `git pull --ff-only` |
| Connect a newly installed client | `./install.sh` |
| Remove this project's registrations and links | `./uninstall.sh` |

Review updates before running new scripts. Uninstall before moving or deleting the checkout.
