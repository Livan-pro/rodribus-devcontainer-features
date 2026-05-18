#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

IMPORT_ROOT="/mnt/pi-coding-agent-import"
SESSION_STORAGE_PATH="/mnt/pi-coding-agent-sessions"
PI_AGENT_DIR="${HOME}/.pi/agent"

mkdir -p "${IMPORT_ROOT}"

cat > "${IMPORT_ROOT}/settings.json" <<'EOF'
{
  "theme": "dark",
  "sessionDir": "/old/session/path"
}
EOF

/usr/local/share/pi-coding-agent-feature/post-start.sh > /tmp/pi-coding-agent-session-bind.log 2>&1

check "session storage path is mounted" mountpoint -q "${SESSION_STORAGE_PATH}"
check "session dir overridden" grep -Fq '"sessionDir": "/mnt/pi-coding-agent-sessions"' "${PI_AGENT_DIR}/settings.json"
check "existing settings preserved" grep -q '"theme": "dark"' "${PI_AGENT_DIR}/settings.json"
check "override warning emitted" grep -q 'overrides sessionDir' /tmp/pi-coding-agent-session-bind.log

reportResults