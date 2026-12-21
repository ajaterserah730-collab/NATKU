
#!/usr/bin/env bash

set -e

if ! command -v claude >/dev/null 2>&1; then
    echo "Claude Code belum terinstall."
    exit 1
fi

SESSION="${CLAUDE_TMUX_SESSION:-claude}"

if [[ $# -gt 0 ]]; then
    exec claude "$@"
fi

if command -v tmux >/dev/null 2>&1; then
    exec tmux new-session -A -s "$SESSION" claude
else
    exec claude
fi
