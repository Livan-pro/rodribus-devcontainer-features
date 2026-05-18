#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

IMPORT_ROOT="/mnt/pi-coding-agent-import"
PI_AGENT_DIR="${HOME}/.pi/agent"

sudo mkdir -p "${IMPORT_ROOT}/skills/format-json" "${IMPORT_ROOT}/prompts" "${IMPORT_ROOT}/themes" "${IMPORT_ROOT}/extensions/local-dev-helper"
sudo chown -R "$(id -un):$(id -gn)" "${IMPORT_ROOT}"

cat > "${IMPORT_ROOT}/auth.json" <<'EOF'
{
  "openai": {
    "type": "api_key",
    "key": "OPENAI_API_KEY"
  }
}
EOF

cat > "${IMPORT_ROOT}/settings.json" <<'EOF'
{
  "defaultProvider": "openai",
  "theme": "night-owl"
}
EOF

cat > "${IMPORT_ROOT}/keybindings.json" <<'EOF'
{
  "app.exit": ["ctrl+d"]
}
EOF

cat > "${IMPORT_ROOT}/models.json" <<'EOF'
{
  "providers": {
    "local-llm": {
      "baseUrl": "http://localhost:11434/v1",
      "api": "openai-completions",
      "apiKey": "ollama",
      "models": [
        {
          "id": "llama3.1:8b"
        }
      ]
    }
  }
}
EOF

cat > "${IMPORT_ROOT}/skills/format-json/SKILL.md" <<'EOF'
---
name: format-json
description: Formats JSON payloads.
---

# Format JSON
EOF

cat > "${IMPORT_ROOT}/prompts/review.md" <<'EOF'
---
description: Review staged changes
---

Review the staged changes.
EOF

cat > "${IMPORT_ROOT}/themes/night-owl.json" <<'EOF'
{
  "$schema": "https://raw.githubusercontent.com/earendil-works/pi/main/packages/coding-agent/src/modes/interactive/theme/theme-schema.json",
  "name": "night-owl",
  "colors": {
    "accent": "",
    "border": "",
    "borderAccent": "",
    "borderMuted": "",
    "success": "",
    "error": "",
    "warning": "",
    "muted": "",
    "dim": "",
    "text": "",
    "thinkingText": "",
    "selectedBg": "",
    "userMessageBg": "",
    "userMessageText": "",
    "customMessageBg": "",
    "customMessageText": "",
    "customMessageLabel": "",
    "toolPendingBg": "",
    "toolSuccessBg": "",
    "toolErrorBg": "",
    "toolTitle": "",
    "toolOutput": "",
    "mdHeading": "",
    "mdLink": "",
    "mdLinkUrl": "",
    "mdCode": "",
    "mdCodeBlock": "",
    "mdCodeBlockBorder": "",
    "mdQuote": "",
    "mdQuoteBorder": "",
    "mdHr": "",
    "mdListBullet": "",
    "toolDiffAdded": "",
    "toolDiffRemoved": "",
    "toolDiffContext": "",
    "syntaxComment": "",
    "syntaxKeyword": "",
    "syntaxFunction": "",
    "syntaxVariable": "",
    "syntaxString": "",
    "syntaxNumber": "",
    "syntaxType": "",
    "syntaxOperator": "",
    "syntaxPunctuation": "",
    "thinkingOff": "",
    "thinkingMinimal": "",
    "thinkingLow": "",
    "thinkingMedium": "",
    "thinkingHigh": "",
    "thinkingXhigh": "",
    "bashMode": ""
  }
}
EOF

cat > "${IMPORT_ROOT}/extensions/local-dev-helper/manifest.json" <<'EOF'
{
  "name": "local-dev-helper",
  "version": "1.0.0"
}
EOF

/usr/local/share/pi-coding-agent-feature/post-start.sh > /tmp/pi-coding-agent-imports.log 2>&1

check "running as non-root user" test "$(whoami)" = "vscode"
check "mapAll override warning emitted" grep -q 'mapAllConfigurations=true overrides individual map\* options' /tmp/pi-coding-agent-imports.log
check "auth copied" test -f "${PI_AGENT_DIR}/auth.json"
check "auth permissions normalized" bash -c 'test "$(stat -c %a "$1")" = "600"' _ "${PI_AGENT_DIR}/auth.json"
check "settings copied" grep -q '"theme": "night-owl"' "${PI_AGENT_DIR}/settings.json"
check "keybindings copied" grep -q 'app.exit' "${PI_AGENT_DIR}/keybindings.json"
check "models copied" grep -q 'llama3.1:8b' "${PI_AGENT_DIR}/models.json"
check "skill copied" test -f "${PI_AGENT_DIR}/skills/format-json/SKILL.md"
check "prompt copied" test -f "${PI_AGENT_DIR}/prompts/review.md"
check "theme copied" test -f "${PI_AGENT_DIR}/themes/night-owl.json"
check "extension copied" test -f "${PI_AGENT_DIR}/extensions/local-dev-helper/manifest.json"

reportResults