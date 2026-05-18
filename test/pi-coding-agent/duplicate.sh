#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

check "pi command available after duplicate install" pi --version
check "runtime helper installed after duplicate install" test -x /usr/local/share/pi-coding-agent-feature/post-start.sh
check "randomized duplicate options exported" bash -c '[ -n "${VERSION:-}" ] && [ -n "${SESSIONPERSISTENCEMODE:-}" ] && [ -n "${MAPALLCONFIGURATIONS:-}" ]'
check "default duplicate options exported" bash -c '[ -n "${VERSION__DEFAULT:-}" ] && [ -n "${SESSIONPERSISTENCEMODE__DEFAULT:-}" ] && [ -n "${MAPALLCONFIGURATIONS__DEFAULT:-}" ]'
check "duplicate mode changed at least one option" bash -c '[ "${VERSION}" != "${VERSION__DEFAULT}" ] || [ "${SESSIONPERSISTENCEMODE}" != "${SESSIONPERSISTENCEMODE__DEFAULT}" ] || [ "${MAPALLCONFIGURATIONS}" != "${MAPALLCONFIGURATIONS__DEFAULT}" ]'
check "startup hook remains re-runnable after duplicate install" bash -c '/usr/local/share/pi-coding-agent-feature/post-start.sh >/tmp/pi-coding-agent-duplicate.log 2>&1 && /usr/local/share/pi-coding-agent-feature/post-start.sh >>/tmp/pi-coding-agent-duplicate.log 2>&1'

reportResults