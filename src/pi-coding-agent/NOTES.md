## Overview

This feature installs Pi with npm, runs `pi update --extensions` during feature setup for packages already visible during image build, verifies the installation with `pi --version`, and can import selected Pi configuration resources from a staging directory every time the container starts.

The feature never installs Node.js or npm on your behalf. Add a Node-capable feature or use an image that already includes npm before enabling `pi-coding-agent`.

## Import Root Layout

When configuration import is enabled, the feature expects a single staging root mounted inside the container. The following files and directories are recognized:

```text
/mnt/pi-coding-agent-import
├── auth.json
├── extensions/
├── keybindings.json
├── models.json
├── settings.json
├── prompts/
├── skills/
└── themes/
```

Mounting the host `~/.pi/agent` directory directly to the import root works well because Pi already stores the same resources there. If `mapAllConfigurations` is enabled, all supported resources from this root are imported, including `extensions/`, and any individual `map*` flags are ignored with a warning.

## Example: Reuse Host Pi Configuration

```jsonc
{
  "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
  "features": {
    "ghcr.io/devcontainers/features/node:2": {
      "version": "lts"
    },
    "ghcr.io/rodribus/devcontainer-features/pi-coding-agent:1": {
      "configImportRoot": "/mnt/pi-coding-agent-import",
      "mapAllConfigurations": true
    }
  },
  "mounts": [
    {
      "source": "${localEnv:HOME}/.pi/agent",
      "target": "/mnt/pi-coding-agent-import",
      "type": "bind"
    }
  ]
}
```

Imports use copy-if-newer behavior. Missing staged sources only produce warnings and do not block container startup.

If `settings.json` is imported, the startup hook also runs `pi update --extensions` once per imported settings change. This preinstalls Pi packages referenced by the imported settings so the first interactive `pi` run does not need to install them again.

## Example: Persistent Session Storage

The feature treats session persistence as live storage, not as a copied import. In `volume` mode, the feature mounts a per-devcontainer named volume automatically and updates `~/.pi/agent/settings.json` so Pi uses that managed path as `sessionDir`. In `bind` mode, the user still defines the mount in `devcontainer.json`.

Bind mount example:

```jsonc
{
  "features": {
    "ghcr.io/devcontainers/features/node:2": {
      "version": "lts"
    },
    "ghcr.io/rodribus/devcontainer-features/pi-coding-agent:1": {
      "sessionPersistenceMode": "bind",
      "sessionStoragePath": "/mnt/pi-coding-agent-sessions"
    }
  },
  "mounts": [
    {
      "source": "${localEnv:HOME}/.pi/agent/sessions",
      "target": "/mnt/pi-coding-agent-sessions",
      "type": "bind"
    }
  ]
}
```

Named volume example:

```jsonc
{
  "features": {
    "ghcr.io/devcontainers/features/node:2": {
      "version": "lts"
    },
    "ghcr.io/rodribus/devcontainer-features/pi-coding-agent:1": {
      "sessionPersistenceMode": "volume"
    }
  }
}
```

Volume mode stores sessions in a feature-managed named volume mounted at `/mnt/pi-coding-agent-managed-sessions`. Do not add your own mount for that path.

If imported `settings.json` already defines `sessionDir`, the feature logs a warning and overrides that value while session persistence is enabled. If `sessionStoragePath` is set while `sessionPersistenceMode=volume`, the feature ignores it and uses the managed volume path instead.

Using the same live session storage from host Pi and container Pi at the same time can corrupt sessions.

## Tested Base Image

The repository test suite runs the feature against `mcr.microsoft.com/devcontainers/base:ubuntu`.

The repository test suite also includes a duplicate-install assertion via `test/pi-coding-agent/duplicate.sh`, so `devcontainer features test` now exercises the feature twice with distinct option sets to catch idempotency regressions.

Because duplicate-style tests are generated from the CLI base image, they should be run with a Node-capable base image such as `mcr.microsoft.com/devcontainers/javascript-node:4.0.10-24-bookworm`. This feature intentionally validates that `node` and `npm` already exist rather than installing them itself.