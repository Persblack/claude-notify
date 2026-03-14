#!/bin/bash
# Read stdin JSON from Claude Code Stop hook
MSG=$(python3 -c "import sys,json; d=json.load(sys.stdin); m=d.get('last_assistant_message','Done'); print(m[:120])" 2>/dev/null || echo "Done")

NTFY_TOPIC="${CLAUDE_NOTIFY_TOPIC:-claude-notify-$(whoami)}"
NTFY_SERVER="${CLAUDE_NOTIFY_SERVER:-https://ntfy.sh}"

curl -s -H "Title: ✅ Claude Code" -H "Priority: 3" -H "Tags: robot" -d "$MSG" "$NTFY_SERVER/$NTFY_TOPIC" > /dev/null 2>&1
osascript -e "display notification \"$MSG\" with title \"✅ Claude Code\"" 2>/dev/null
