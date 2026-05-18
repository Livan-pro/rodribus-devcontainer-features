#!/bin/sh

set -eu

FEATURE_NAME="pi-coding-agent"
FEATURE_DIR="$(cd "$(dirname "$0")" && pwd)"
FEATURE_VERSION="${VERSION-}"

fail() {
    echo "${FEATURE_NAME}: error: $*" >&2
    exit 1
}

if [ "$(id -u)" -ne 0 ]; then
    fail "install.sh must run as root."
fi

if [ ! -r /etc/os-release ]; then
    fail "unable to detect the container OS. This feature currently supports Debian and Ubuntu based images."
fi

. /etc/os-release

OS_ID="${ID:-}"
OS_ID_LIKE="${ID_LIKE:-}"
OS_PRETTY_NAME="${PRETTY_NAME:-${OS_ID:-unknown}}"
VERSION="${FEATURE_VERSION}"
export VERSION

case "${OS_ID}" in
    debian|ubuntu)
        ;;
    *)
        case " ${OS_ID_LIKE} " in
            *" debian "*)
                ;;
            *)
                fail "unsupported distribution '${OS_PRETTY_NAME}'. This feature currently supports Debian and Ubuntu based images with bash, node, and npm available."
                ;;
        esac
        ;;
esac

if ! command -v bash >/dev/null 2>&1; then
    fail "bash is required but was not found. Use a Debian or Ubuntu based image that includes bash."
fi

exec bash "${FEATURE_DIR}/install-main.sh" "$@"