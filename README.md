# claude-notify

Push notifications for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) on your phone, watch, and desktop.

Get notified when Claude finishes a task so you can step away without polling. Uses [ntfy.sh](https://ntfy.sh) for mobile/watch delivery and macOS native notifications for desktop.

## How it works

Claude Code supports [hooks](https://docs.anthropic.com/en/docs/claude-code/hooks) — shell commands that run on lifecycle events. claude-notify plugs into the **Stop** hook and sends a notification with a preview of Claude's response every time it finishes.

```
Claude Code stops → hook-notify.sh → ntfy.sh → phone/watch
                                    → osascript → macOS notification center
```

## Setup

### 1. Install the ntfy app

- **iPhone/Apple Watch:** [App Store](https://apps.apple.com/us/app/ntfy/id1625396347)
- **Android:** [Play Store](https://play.google.com/store/apps/details?id=io.heckel.ntfy) or [F-Droid](https://f-droid.org/en/packages/io.heckel.ntfy/)

### 2. Subscribe to your topic

Open the ntfy app and subscribe to a topic. Use something **random and hard to guess** — ntfy.sh topics are public by default (see [Security](#security)).

```
Example: claude-notify-a8f3x9k2
```

### 3. Copy the files

```bash
mkdir -p ~/.claude-notify
cp hook-notify.sh ~/.claude-notify/
cp claude-notify.sh ~/.claude-notify/
chmod +x ~/.claude-notify/hook-notify.sh ~/.claude-notify/claude-notify.sh
```

### 4. Set your topic

Export your topic in your shell profile (`~/.zshrc` or `~/.bashrc`):

```bash
export CLAUDE_NOTIFY_TOPIC="claude-notify-a8f3x9k2"  # use your actual topic
```

### 5. Configure the Claude Code hook

Add the Stop hook to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "/bin/bash ~/.claude-notify/hook-notify.sh"
          }
        ]
      }
    ]
  }
}
```

### 6. Test it

```bash
./claude-notify.sh --test
```

You should see a notification on your phone and desktop.

## Files

| File | Purpose |
|------|---------|
| `hook-notify.sh` | Minimal script for the Claude Code Stop hook. Reads the hook JSON from stdin, extracts a 120-char preview, and sends notifications. |
| `claude-notify.sh` | Full-featured standalone script. Includes a `claude` CLI wrapper (`claude_notify`), a background process watcher (`--watch`), and a test mode (`--test`). |

## Configuration

| Environment Variable | Default | Description |
|---------------------|---------|-------------|
| `CLAUDE_NOTIFY_TOPIC` | `claude-notify-$(whoami)` | Your ntfy topic name |
| `CLAUDE_NOTIFY_SERVER` | `https://ntfy.sh` | ntfy server URL (for self-hosted) |

## Usage modes

### Hook mode (recommended)

The Stop hook runs automatically — no changes to your workflow. Just use Claude Code normally and get notified when it's done.

### Wrapper mode

Source the script and use `claude_notify` instead of `claude`:

```bash
source ~/.claude-notify/claude-notify.sh
claude_notify "fix the auth bug in login.ts"
```

This adds timing info to the notification (e.g., "Task finished in 2m 34s").

### Watch mode

Monitor all Claude Code processes in the background:

```bash
./claude-notify.sh --watch
```

## Security

**ntfy.sh topics are public by default.** Anyone who knows your topic name can read your notifications, which include the first 120 characters of Claude's response.

To stay safe:

- **Use a random topic name** — don't use your username, email, or anything guessable
- **Self-host ntfy** for full control — set `CLAUDE_NOTIFY_SERVER` to your instance
- **Use ntfy access control** — the hosted service supports [token auth and ACLs](https://docs.ntfy.sh/publish/#access-tokens)
- **Be aware of what's sent** — response previews may contain code snippets, file paths, or other project details

## Requirements

- macOS (for `osascript` desktop notifications)
- `python3` (pre-installed on macOS)
- `curl` (pre-installed on macOS)
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)

## License

MIT
