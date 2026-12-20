# agent-hooks

**Write hooks once. Use them across coding agents.**

Claude Code, Codex, OpenCode and Pi each have their own way of running hooks. If you want every agent to start with the same instructions, you have to set up and maintain four separate integrations.

agent-hooks handles those integrations for you. Keep your session-start hooks in one place, and changes take effect across all connected agents the next time you start a session.

## Installation

On macOS or Linux, you'll need Git, a POSIX shell, `realpath` and `jq`.

```sh
git clone https://github.com/minipai/agent-hooks.git
cd agent-hooks
./install.sh
```

The installer detects supported agents on your `PATH` and registers the hooks alongside your existing ones. Keep the checkout in place because the installer links directly to it.

## Supported agents

| Agent | After installation |
| --- | --- |
| Claude Code | Start a new session. |
| Codex CLI | Approve `agent-hooks run session-start` in `/hooks`, then start a new session. |
| OpenCode v2 | Restart OpenCode. |
| Pi | Restart Pi. |

If you install another agent later, run `./install.sh` again.

## Included hooks

### Terminal Context

When you ask an agent to open a new tab, it needs to know which terminal you're using. If you switch between Rex and Herdr, a fixed instruction in `AGENTS.md` can send it to the wrong place.

Terminal Context detects your terminal at the start of each session. In Rex, for example, the agent receives this instruction.

```text
Terminal: Rex. Run `rex skill show` for terminal operations.
With a shared daemon, `REX_BLOCK` and `rex whoami` may point to another pane. Confirm the target session (-s) or block (-b) before acting.
```

In Herdr, it points the agent to `hc --skill` instead. The hook also recognizes kitty, reports tmux separately and uses `TERM_PROGRAM` for other terminals.

### Host Context

An agent running on a remote Linux machine may need to serve a preview over the network. On your Mac, a local URL may be enough. Keep those instructions on each machine so you can share the same `AGENTS.md`.

By default, the hook reports the OS and CPU architecture, for example `Host: macOS, arm64` or `Host: Linux (Ubuntu), x86_64`. It leaves out hostnames, usernames and IP addresses.

To add machine-specific instructions, create `~/.config/agent-hooks/host.md` (or `$XDG_CONFIG_HOME/agent-hooks/host.md`). The file stays outside the checkout. **Its contents are sent to the model**, so keep credentials out of it.

Preview both hooks in your current shell.

```sh
~/.local/bin/agent-hooks run session-start
```

## Update

From the checkout, pull the latest changes.

```sh
git pull --ff-only
```

## Uninstall

Remove the registrations and links before deleting or moving the checkout.

```sh
./uninstall.sh
```
