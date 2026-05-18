#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

IMPORT_ROOT="/mnt/pi-coding-agent-import"
PI_AGENT_DIR="${HOME}/.pi/agent"

mkdir -p "${IMPORT_ROOT}/themes" "${IMPORT_ROOT}/extensions/debug-tool" "${PI_AGENT_DIR}/themes"

cat > "${PI_AGENT_DIR}/settings.json" <<'EOF'
{
  "theme": "container-newer"
}
EOF
touch -d '2024-02-02T00:00:00Z' "${PI_AGENT_DIR}/settings.json"

cat > "${IMPORT_ROOT}/settings.json" <<'EOF'
{
  "theme": "source-older"
}
EOF
touch -d '2024-02-01T00:00:00Z' "${IMPORT_ROOT}/settings.json"

cat > "${IMPORT_ROOT}/themes/source-theme.json" <<'EOF'
{
  "name": "source-theme"
}
EOF
touch -d '2024-02-03T00:00:00Z' "${IMPORT_ROOT}/themes/source-theme.json"

cat > "${IMPORT_ROOT}/extensions/debug-tool/manifest.json" <<'EOF'
{
  "name": "debug-tool"
}
EOF
touch -d '2024-02-03T00:00:00Z' "${IMPORT_ROOT}/extensions/debug-tool/manifest.json"

/usr/local/share/pi-coding-agent-feature/post-start.sh > /tmp/pi-coding-agent-copy.log 2>&1

check "destination newer file is preserved" grep -q 'container-newer' "${PI_AGENT_DIR}/settings.json"
check "theme directory imported" test -f "${PI_AGENT_DIR}/themes/source-theme.json"
check "extensions directory imported" test -f "${PI_AGENT_DIR}/extensions/debug-tool/manifest.json"
check "missing auth warning emitted" grep -q 'auth.json' /tmp/pi-coding-agent-copy.log

cat > "${IMPORT_ROOT}/settings.json" <<'EOF'
{
  "theme": "source-newer"
}
EOF
touch -d '2024-02-04T00:00:00Z' "${IMPORT_ROOT}/settings.json"

/usr/local/share/pi-coding-agent-feature/post-start.sh >> /tmp/pi-coding-agent-copy.log 2>&1

check "newer source overwrites destination" grep -q 'source-newer' "${PI_AGENT_DIR}/settings.json"

reportResults