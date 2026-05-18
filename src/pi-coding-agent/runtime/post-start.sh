#!/usr/bin/env bash

set -euo pipefail

FEATURE_NAME="pi-coding-agent"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -f "${SCRIPT_DIR}/options.env" ]]; then
    # shellcheck disable=SC1091
    source "${SCRIPT_DIR}/options.env"
fi

CONFIG_IMPORT_ROOT="${CONFIGIMPORTROOT:-/mnt/pi-coding-agent-import}"
SESSION_PERSISTENCE_MODE="${SESSIONPERSISTENCEMODE:-none}"
SESSION_STORAGE_PATH="${SESSIONSTORAGEPATH:-/mnt/pi-coding-agent-sessions}"
DEFAULT_SESSION_STORAGE_PATH="/mnt/pi-coding-agent-sessions"
MANAGED_SESSION_STORAGE_PATH="/mnt/pi-coding-agent-managed-sessions"

log() {
    echo "${FEATURE_NAME}: $*"
}

warn() {
    echo "${FEATURE_NAME}: warning: $*" >&2
}

hash_file() {
    local file_path="$1"

    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "${file_path}" | awk '{print $1}'
        return 0
    fi

    if command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "${file_path}" | awk '{print $1}'
        return 0
    fi

    cksum "${file_path}" | awk '{print $1 ":" $2}'
}

is_enabled() {
    [[ "${1:-false}" == "true" ]]
}

should_import_mapping() {
    local import_all="$1"
    local option_value="$2"

    if [[ "${import_all}" == "true" ]]; then
        return 0
    fi

    is_enabled "${option_value}"
}

copy_file_if_newer() {
    local label="$1"
    local source_path="$2"
    local target_path="$3"

    if [[ ! -e "${source_path}" ]]; then
        warn "Requested ${label} import but '${source_path}' does not exist."
        return 0
    fi

    if [[ ! -f "${source_path}" ]]; then
        warn "Requested ${label} import but '${source_path}' is not a file."
        return 0
    fi

    mkdir -p "$(dirname "${target_path}")"

    if [[ -e "${target_path}" && ! "${target_path}" -ot "${source_path}" ]]; then
        log "Skipped ${label}; destination is up to date."
        return 0
    fi

    cp -f "${source_path}" "${target_path}"
    touch -r "${source_path}" "${target_path}"

    if [[ "$(basename "${target_path}")" == "auth.json" ]]; then
        chmod 600 "${target_path}" || true
    fi

    log "Imported ${label}."
}

copy_directory_if_newer() {
    local label="$1"
    local source_path="$2"
    local target_path="$3"

    if [[ ! -e "${source_path}" ]]; then
        warn "Requested ${label} import but '${source_path}' does not exist."
        return 0
    fi

    if [[ ! -d "${source_path}" ]]; then
        warn "Requested ${label} import but '${source_path}' is not a directory."
        return 0
    fi

    mkdir -p "${target_path}"
    cp -dRu --preserve=mode,timestamps "${source_path}/." "${target_path}/"
    log "Imported ${label}."
}

sync_requested_imports() {
    local mapping_requested=false
    local map_all=false
    local individual_mapping_requested=false

    if is_enabled "${MAPALLCONFIGURATIONS:-false}"; then
        map_all=true
    fi

    if is_enabled "${MAPAUTH:-false}" || \
        is_enabled "${MAPSETTINGS:-false}" || \
        is_enabled "${MAPKEYBINDINGS:-false}" || \
        is_enabled "${MAPSKILLS:-false}" || \
        is_enabled "${MAPPROMPTS:-false}" || \
        is_enabled "${MAPTHEMES:-false}" || \
        is_enabled "${MAPEXTENSIONS:-false}" || \
        is_enabled "${MAPMODELS:-false}"; then
        individual_mapping_requested=true
    fi

    if [[ "${map_all}" == "true" && "${individual_mapping_requested}" == "true" ]]; then
        warn "mapAllConfigurations=true overrides individual map* options. The specific map options are being ignored."
    fi

    if [[ "${map_all}" == "true" || "${individual_mapping_requested}" == "true" ]]; then
        mapping_requested=true
    fi

    if [[ "${mapping_requested}" != "true" ]]; then
        return 0
    fi

    if [[ ! -d "${CONFIG_IMPORT_ROOT}" ]]; then
        warn "Config import root '${CONFIG_IMPORT_ROOT}' does not exist. Skipping requested imports."
        return 0
    fi

    if should_import_mapping "${map_all}" "${MAPAUTH:-false}"; then
        copy_file_if_newer "auth.json" "${CONFIG_IMPORT_ROOT}/auth.json" "${PI_AGENT_DIR}/auth.json"
    fi

    if should_import_mapping "${map_all}" "${MAPSETTINGS:-false}"; then
        copy_file_if_newer "settings.json" "${CONFIG_IMPORT_ROOT}/settings.json" "${PI_AGENT_DIR}/settings.json"
    fi

    if should_import_mapping "${map_all}" "${MAPKEYBINDINGS:-false}"; then
        copy_file_if_newer "keybindings.json" "${CONFIG_IMPORT_ROOT}/keybindings.json" "${PI_AGENT_DIR}/keybindings.json"
    fi

    if should_import_mapping "${map_all}" "${MAPMODELS:-false}"; then
        copy_file_if_newer "models.json" "${CONFIG_IMPORT_ROOT}/models.json" "${PI_AGENT_DIR}/models.json"
    fi

    if should_import_mapping "${map_all}" "${MAPSKILLS:-false}"; then
        copy_directory_if_newer "skills" "${CONFIG_IMPORT_ROOT}/skills" "${PI_AGENT_DIR}/skills"
    fi

    if should_import_mapping "${map_all}" "${MAPPROMPTS:-false}"; then
        copy_directory_if_newer "prompts" "${CONFIG_IMPORT_ROOT}/prompts" "${PI_AGENT_DIR}/prompts"
    fi

    if should_import_mapping "${map_all}" "${MAPTHEMES:-false}"; then
        copy_directory_if_newer "themes" "${CONFIG_IMPORT_ROOT}/themes" "${PI_AGENT_DIR}/themes"
    fi

    if should_import_mapping "${map_all}" "${MAPEXTENSIONS:-false}"; then
        copy_directory_if_newer "extensions" "${CONFIG_IMPORT_ROOT}/extensions" "${PI_AGENT_DIR}/extensions"
    fi
}

sync_extension_packages_if_needed() {
    local map_all=false
    local settings_path="${PI_AGENT_DIR}/settings.json"
    local state_dir="${PI_AGENT_DIR}/.pi-coding-agent-feature"
    local state_file="${state_dir}/settings-package-sync.hash"
    local settings_hash=""
    local previous_hash=""

    if is_enabled "${MAPALLCONFIGURATIONS:-false}"; then
        map_all=true
    fi

    if ! should_import_mapping "${map_all}" "${MAPSETTINGS:-false}"; then
        return 0
    fi

    if [[ ! -f "${settings_path}" ]]; then
        return 0
    fi

    if ! command -v pi >/dev/null 2>&1; then
        warn "pi is not available at container startup, so package sync from imported settings was skipped."
        return 0
    fi

    settings_hash="$(hash_file "${settings_path}")"
    if [[ -f "${state_file}" ]]; then
        previous_hash="$(cat "${state_file}")"
    fi

    if [[ -n "${previous_hash}" && "${previous_hash}" == "${settings_hash}" ]]; then
        return 0
    fi

    log "Synchronizing Pi packages from imported settings."
    if ! pi update --extensions; then
        warn "Failed to synchronize Pi packages from imported settings. Pi may still install missing packages on first run."
        return 0
    fi

    mkdir -p "${state_dir}"
    printf '%s\n' "${settings_hash}" > "${state_file}"
    log "Synchronized Pi packages from imported settings."
}

configure_session_storage() {
    local resolved_session_storage_path=""

    case "${SESSION_PERSISTENCE_MODE}" in
        none)
            return 0
            ;;
        bind)
            resolved_session_storage_path="${SESSION_STORAGE_PATH}"
            ;;
        volume)
            resolved_session_storage_path="${MANAGED_SESSION_STORAGE_PATH}"

            if [[ "${SESSION_STORAGE_PATH}" != "${DEFAULT_SESSION_STORAGE_PATH}" ]]; then
                warn "sessionStoragePath is ignored when sessionPersistenceMode=volume. Using feature-managed session storage at '${MANAGED_SESSION_STORAGE_PATH}'."
            fi
            ;;
        *)
            warn "Unsupported sessionPersistenceMode '${SESSION_PERSISTENCE_MODE}'. Skipping session storage setup."
            return 0
            ;;
    esac

    if [[ ! -d "${resolved_session_storage_path}" ]]; then
        warn "sessionPersistenceMode=${SESSION_PERSISTENCE_MODE} was requested but '${resolved_session_storage_path}' does not exist as a mounted directory. Skipping session storage setup."
        return 0
    fi

    if command -v mountpoint >/dev/null 2>&1 && ! mountpoint -q "${resolved_session_storage_path}"; then
        warn "sessionPersistenceMode=${SESSION_PERSISTENCE_MODE} requires '${resolved_session_storage_path}' to be a mounted directory, but it is not a mountpoint. Skipping session storage setup."
        return 0
    fi

    if [[ ! -w "${resolved_session_storage_path}" ]]; then
        warn "session storage path '${resolved_session_storage_path}' is not writable by $(id -un). Skipping session storage setup."
        return 0
    fi

    if ! command -v node >/dev/null 2>&1; then
        warn "node is not available at container startup, so session storage settings could not be updated."
        return 0
    fi

    if ! node "${SCRIPT_DIR}/settings-helper.mjs" \
        --file "${PI_AGENT_DIR}/settings.json" \
        --session-dir "${resolved_session_storage_path}" \
        --mode "${SESSION_PERSISTENCE_MODE}" \
        --feature-name "${FEATURE_NAME}"; then
        warn "Failed to update Pi settings for session storage."
        return 0
    fi

    log "Configured ${SESSION_PERSISTENCE_MODE} session storage at '${resolved_session_storage_path}'."
}

main() {
    local current_home="${HOME:-}"

    if [[ -z "${current_home}" ]]; then
        warn "HOME is not set. Skipping Pi configuration sync."
        return 0
    fi

    PI_AGENT_DIR="${current_home}/.pi/agent"
    mkdir -p "${current_home}/.pi" "${PI_AGENT_DIR}"
    chmod 700 "${current_home}/.pi" "${PI_AGENT_DIR}" 2>/dev/null || true

    sync_requested_imports
    configure_session_storage
    sync_extension_packages_if_needed
}

if ! main "$@"; then
    warn "Unexpected failure during startup sync. Pi remains installed, but configuration import did not complete."
fi

exit 0