#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

check "pinned Pi version installed" bash -c 'test "$(pi --version 2>&1 | tr -d "\r\n")" = "0.75.1"'

reportResults