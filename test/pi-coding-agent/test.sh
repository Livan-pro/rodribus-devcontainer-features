#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

check "pi command available" pi --version
check "runtime helper installed" test -x /usr/local/share/pi-coding-agent-feature/post-start.sh
check "default startup leaves settings untouched" bash -c "[ ! -f \"$HOME/.pi/agent/settings.json\" ]"

reportResults