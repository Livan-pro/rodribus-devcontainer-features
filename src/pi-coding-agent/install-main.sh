#!/usr/bin/env bash

set -euo pipefail

FEATURE_NAME="pi-coding-agent"
PACKAGE_NAME="@earendil-works/pi-coding-agent"
VERSION="${VERSION:-latest}"
FEATURE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME_DIR="/usr/local/share/pi-coding-agent-feature"
OPTIONS_FILE="${RUNTIME_DIR}/options.env"
DEFAULT_IMPORT_ROOT="/mnt/pi-coding-agent-import"
DEFAULT_SESSION_STORAGE_PATH="/mnt/pi-coding-agent-sessions"
MANAGED_SESSION_STORAGE_PATH="/mnt/pi-coding-agent-managed-sessions"

log() {
    echo "${FEATURE_NAME}: $*"
}

fail() {
    echo "${FEATURE_NAME}: error: $*" >&2
    exit 1
}

write_option() {
    local name="$1"
    local value="$2"
    printf '%s=%q\n' "${name}" "${value}" >> "${OPTIONS_FILE}"
}

if ! command -v npm >/dev/null 2>&1; then
    fail "npm is required to install Pi. This feature does not install Node.js or npm for you. Add npm to the dev container before using this feature."
fi

if ! command -v node >/dev/null 2>&1; then
    fail "node is required alongside npm so the runtime helper can update Pi settings."
fi

package_spec="${PACKAGE_NAME}"
if [[ -n "${VERSION}" && "${VERSION}" != "latest" ]]; then
    package_spec="${PACKAGE_NAME}@${VERSION}"
fi

log "Installing ${package_spec}"
npm install -g "${package_spec}"

installed_version="$(pi --version 2>/dev/null)" || fail "Pi was installed, but 'pi --version' failed."

log "Installing bundled Pi extensions"
pi update --extensions || fail "Pi was installed, but 'pi update --extensions' failed."

mkdir -p "${MANAGED_SESSION_STORAGE_PATH}"
chmod 1777 "${MANAGED_SESSION_STORAGE_PATH}"

mkdir -p "${RUNTIME_DIR}"
cp -r "${FEATURE_DIR}/runtime/." "${RUNTIME_DIR}/"
chmod 755 "${RUNTIME_DIR}/post-start.sh"

: > "${OPTIONS_FILE}"
write_option "CONFIGIMPORTROOT" "${CONFIGIMPORTROOT:-${DEFAULT_IMPORT_ROOT}}"
write_option "MAPALLCONFIGURATIONS" "${MAPALLCONFIGURATIONS:-false}"
write_option "MAPAUTH" "${MAPAUTH:-false}"
write_option "MAPSETTINGS" "${MAPSETTINGS:-false}"
write_option "MAPKEYBINDINGS" "${MAPKEYBINDINGS:-false}"
write_option "MAPSKILLS" "${MAPSKILLS:-false}"
write_option "MAPPROMPTS" "${MAPPROMPTS:-false}"
write_option "MAPTHEMES" "${MAPTHEMES:-false}"
write_option "MAPEXTENSIONS" "${MAPEXTENSIONS:-false}"
write_option "MAPMODELS" "${MAPMODELS:-false}"
write_option "SESSIONPERSISTENCEMODE" "${SESSIONPERSISTENCEMODE:-none}"
write_option "SESSIONSTORAGEPATH" "${SESSIONSTORAGEPATH:-${DEFAULT_SESSION_STORAGE_PATH}}"

log "Pi ${installed_version} installed successfully"