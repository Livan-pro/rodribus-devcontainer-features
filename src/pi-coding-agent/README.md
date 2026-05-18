# Pi Coding Agent (pi-coding-agent)

Installs Pi with npm and optionally synchronizes selected Pi configuration into the dev container at startup.

When `settings.json` is imported, the startup hook also runs `pi update --extensions` once per imported settings change so Pi packages referenced there are installed before the first interactive run.

This feature currently supports Debian and Ubuntu based images. Node.js, npm, and bash must already be present in the dev container image or provided by other Features.

## Example Usage

```json
"features": {
    "ghcr.io/devcontainers/features/node:2": {
        "version": "lts"
    },
    "ghcr.io/rodribus/devcontainer-features/pi-coding-agent:1": {
        "version": "latest"
    }
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| version | Version of @earendil-works/pi-coding-agent to install. | string | latest |
| configImportRoot | In-container staging root from which selected Pi configuration files are copied at startup. | string | /mnt/pi-coding-agent-import |
| mapAllConfigurations | Import all supported Pi configuration files and directories from configImportRoot. When enabled, individual map* options are ignored and a warning is logged if any are also set. | boolean | false |
| mapAuth | Copy auth.json from the import root into ~/.pi/agent/auth.json if the source exists and is newer. | boolean | false |
| mapSettings | Copy settings.json from the import root into ~/.pi/agent/settings.json if the source exists and is newer. | boolean | false |
| mapKeybindings | Copy keybindings.json from the import root into ~/.pi/agent/keybindings.json if the source exists and is newer. | boolean | false |
| mapSkills | Copy the skills directory from the import root into ~/.pi/agent/skills using copy-if-newer behavior. | boolean | false |
| mapPrompts | Copy the prompts directory from the import root into ~/.pi/agent/prompts using copy-if-newer behavior. | boolean | false |
| mapThemes | Copy the themes directory from the import root into ~/.pi/agent/themes using copy-if-newer behavior. | boolean | false |
| mapExtensions | Copy the extensions directory from the import root into ~/.pi/agent/extensions using copy-if-newer behavior. | boolean | false |
| mapModels | Copy models.json from the import root into ~/.pi/agent/models.json if the source exists and is newer. | boolean | false |
| sessionPersistenceMode | Use a user-managed bind mount or a feature-managed named volume as Pi session storage. Volume mode mounts a per-devcontainer named volume automatically. | string | none |
| sessionStoragePath | Mounted in-container path to use as live Pi session storage when sessionPersistenceMode is bind. Ignored when sessionPersistenceMode is volume. | string | /mnt/pi-coding-agent-sessions |

## Notes

See [NOTES.md](https://github.com/RodriBus/devcontainer-features/blob/main/src/pi-coding-agent/NOTES.md) for staging-root layout, session persistence examples, and test coverage details.