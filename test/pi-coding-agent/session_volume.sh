#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

SESSION_STORAGE_PATH="/mnt/pi-coding-agent-managed-sessions"
PI_AGENT_DIR="${HOME}/.pi/agent"

/usr/local/share/pi-coding-agent-feature/post-start.sh > /tmp/pi-coding-agent-session-volume.log 2>&1

check "running as non-root user" test "$(whoami)" = "vscode"
check "session storage path is mounted" mountpoint -q "${SESSION_STORAGE_PATH}"
check "settings file created for volume-backed sessions" test -f "${PI_AGENT_DIR}/settings.json"
check "session dir points to managed volume path" grep -Fq '"sessionDir": "/mnt/pi-coding-agent-managed-sessions"' "${PI_AGENT_DIR}/settings.json"
check "no override warning when settings were absent" bash -c "! grep -q 'overrides sessionDir' /tmp/pi-coding-agent-session-volume.log"
check "volume mode configured successfully" grep -Fq "Configured volume session storage at '/mnt/pi-coding-agent-managed-sessions'." /tmp/pi-coding-agent-session-volume.log

reportResults