#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

check "Node available" node --version
check "npm available" npm --version
check "Pi available" pi --version

reportResults
