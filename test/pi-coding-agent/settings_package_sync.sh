#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

IMPORT_ROOT="/mnt/pi-coding-agent-import"
PI_AGENT_DIR="${HOME}/.pi/agent"
MOCK_BIN="/tmp/pi-coding-agent-mock-bin"
MOCK_LOG="/tmp/pi-coding-agent-mock-pi.log"

mkdir -p "${IMPORT_ROOT}" "${MOCK_BIN}"

cat > "${MOCK_BIN}/pi" <<'EOF'
#!/usr/bin/env bash

set -euo pipefail

printf '%s\n' "$*" >> /tmp/pi-coding-agent-mock-pi.log
exit 0
EOF

chmod +x "${MOCK_BIN}/pi"
export PATH="${MOCK_BIN}:${PATH}"

cat > "${IMPORT_ROOT}/settings.json" <<'EOF'
{
  "theme": "night-owl"
}
EOF

/usr/local/share/pi-coding-agent-feature/post-start.sh > /tmp/pi-coding-agent-package-sync.log 2>&1

check "settings imported before package sync" grep -q '"theme": "night-owl"' "${PI_AGENT_DIR}/settings.json"
check "runtime package sync invoked" grep -Fxq 'update --extensions' "${MOCK_LOG}"

: > "${MOCK_LOG}"
/usr/local/share/pi-coding-agent-feature/post-start.sh >> /tmp/pi-coding-agent-package-sync.log 2>&1

check "unchanged settings do not trigger another package sync" bash -c '[ ! -s "$1" ]' _ "${MOCK_LOG}"

cat > "${IMPORT_ROOT}/settings.json" <<'EOF'
{
  "theme": "light"
}
EOF

/usr/local/share/pi-coding-agent-feature/post-start.sh >> /tmp/pi-coding-agent-package-sync.log 2>&1

check "updated settings trigger package sync again" grep -Fxq 'update --extensions' "${MOCK_LOG}"
check "updated settings imported" grep -q '"theme": "light"' "${PI_AGENT_DIR}/settings.json"

reportResults