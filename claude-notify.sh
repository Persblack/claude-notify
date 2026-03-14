#!/bin/bash
# ============================================================
# claude-notify.sh — Claude Code wrapper with Apple Watch alerts
# ============================================================
# Wraps `claude` CLI so you get a push notification on your
# iPhone (→ Apple Watch) whenever a task finishes or errors.
#
# Uses ntfy.sh (free, no account needed).
# Install: https://ntfy.sh (subscribe to your topic on the iOS app)
# ============================================================

# ── Configuration ──────────────────────────────────────────
# Pick a unique, hard-to-guess topic name (this is your "channel")
NTFY_TOPIC="${CLAUDE_NOTIFY_TOPIC:-claude-notify-$(whoami)}"
NTFY_SERVER="${CLAUDE_NOTIFY_SERVER:-https://ntfy.sh}"

# Optional: Pushover (comment out ntfy and uncomment pushover below)
# PUSHOVER_USER_KEY=""
# PUSHOVER_APP_TOKEN=""

# ── Notification function ──────────────────────────────────
send_notification() {
    local title="$1"
    local message="$2"
    local priority="${3:-default}"  # low, default, high, urgent

    # Map priority to ntfy values
    local ntfy_priority="3"
    case "$priority" in
        low)    ntfy_priority="2" ;;
        high)   ntfy_priority="4" ;;
        urgent) ntfy_priority="5" ;;
    esac

    # ── ntfy.sh (default) ──
    curl -s \
        -H "Title: $title" \
        -H "Priority: $ntfy_priority" \
        -H "Tags: robot" \
        -d "$message" \
        "$NTFY_SERVER/$NTFY_TOPIC" > /dev/null 2>&1

    # ── Pushover (alternative, uncomment if preferred) ──
    # curl -s \
    #     --form-string "token=$PUSHOVER_APP_TOKEN" \
    #     --form-string "user=$PUSHOVER_USER_KEY" \
    #     --form-string "title=$title" \
    #     --form-string "message=$message" \
    #     --form-string "priority=${priority_map[$priority]:-0}" \
    #     https://api.pushover.net/1/messages.json > /dev/null 2>&1

    # Also show macOS notification (for when you're at the desk)
    osascript -e "display notification \"$message\" with title \"$title\"" 2>/dev/null
}

# ── Main wrapper ───────────────────────────────────────────
claude_notify() {
    local start_time=$(date +%s)
    local task_preview="${*:1:10}"  # First 10 words for context

    # Pass everything through to the real claude command
    command claude "$@"
    local exit_code=$?

    local end_time=$(date +%s)
    local duration=$(( end_time - start_time ))
    local duration_fmt=$(printf '%dm %ds' $((duration / 60)) $((duration % 60)))

    if [ $exit_code -eq 0 ]; then
        send_notification \
            "✅ Claude Code Done" \
            "Task finished in ${duration_fmt}" \
            "default"
    else
        send_notification \
            "❌ Claude Code Failed" \
            "Exit code $exit_code after ${duration_fmt}" \
            "high"
    fi

    return $exit_code
}

# ── Process watcher mode ───────────────────────────────────
# Run this in the background to catch ALL Claude Code processes,
# even ones not started via the wrapper.
watch_claude_processes() {
    echo "👀 Watching for Claude Code processes..."
    echo "   Topic: $NTFY_TOPIC"
    echo "   Press Ctrl+C to stop"
    echo ""

    declare -A tracked_pids

    while true; do
        # Find running claude processes
        while IFS= read -r line; do
            pid=$(echo "$line" | awk '{print $1}')
            if [[ -z "${tracked_pids[$pid]}" ]]; then
                tracked_pids[$pid]=$(date +%s)
                echo "📡 Tracking Claude Code process (PID: $pid)"
            fi
        done < <(pgrep -f "claude" 2>/dev/null | while read p; do
            # Filter to actual Claude Code CLI processes
            if ps -p "$p" -o command= 2>/dev/null | grep -q "claude"; then
                echo "$p"
            fi
        done)

        # Check if tracked processes have ended
        for pid in "${!tracked_pids[@]}"; do
            if ! kill -0 "$pid" 2>/dev/null; then
                start_time=${tracked_pids[$pid]}
                end_time=$(date +%s)
                duration=$(( end_time - start_time ))
                duration_fmt=$(printf '%dm %ds' $((duration / 60)) $((duration % 60)))

                # Try to get exit code (may not always work)
                wait "$pid" 2>/dev/null
                exit_code=$?

                if [ $exit_code -eq 0 ]; then
                    send_notification \
                        "✅ Claude Code Done" \
                        "Process $pid finished in ${duration_fmt}" \
                        "default"
                else
                    send_notification \
                        "❌ Claude Code Stopped" \
                        "Process $pid ended (${duration_fmt})" \
                        "high"
                fi

                unset tracked_pids[$pid]
                echo "🏁 Process $pid finished"
            fi
        done

        sleep 2
    done
}

# ── CLI interface ──────────────────────────────────────────
case "${1:-}" in
    --watch)
        watch_claude_processes
        ;;
    --test)
        echo "Sending test notification..."
        send_notification "🧪 Test" "Claude Watch notifications are working!" "default"
        echo "Check your phone! Topic: $NTFY_TOPIC"
        ;;
    --topic)
        echo "$NTFY_TOPIC"
        ;;
    --help)
        cat << 'EOF'
Claude Code → Apple Watch Notification Bridge

USAGE:
  As a wrapper (recommended):
    source claude-notify.sh
    claude_notify "fix the auth bug in login.ts"

  As a background watcher:
    ./claude-notify.sh --watch

  Test notifications:
    ./claude-notify.sh --test

  Show your ntfy topic:
    ./claude-notify.sh --topic

SETUP:
  1. Install ntfy app on iPhone (free)
  2. Subscribe to your topic (run --topic to see it)
  3. Source this script in your shell profile
  4. Use claude_notify instead of claude

ENVIRONMENT VARIABLES:
  CLAUDE_NOTIFY_TOPIC    Custom ntfy topic name
  CLAUDE_NOTIFY_SERVER   Custom ntfy server (default: https://ntfy.sh)

EOF
        ;;
    *)
        # If sourced, functions are available. If run directly, show help.
        if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
            "$0" --help
        fi
        ;;
esac
