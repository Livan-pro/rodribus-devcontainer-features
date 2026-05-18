#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

expected_version="$(curl -fsSL --retry 3 --retry-delay 2 https://pi.dev/api/latest-version | sed -n 's/.*"version":"\([^"]*\)".*/\1/p')"

if [[ -z "${expected_version}" ]]; then
	echo "Failed to determine the latest Pi version from https://pi.dev/api/latest-version" >&2
	exit 1
fi

check "pi command available" pi --version
check "latest Pi version installed" bash -c 'test "$(pi --version 2>&1 | tr -d "\r\n")" = "$1"' _ "${expected_version}"
check "runtime helper installed" test -x /usr/local/share/pi-coding-agent-feature/post-start.sh
check "default startup leaves settings untouched" bash -c "[ ! -f \"$HOME/.pi/agent/settings.json\" ]"

reportResults