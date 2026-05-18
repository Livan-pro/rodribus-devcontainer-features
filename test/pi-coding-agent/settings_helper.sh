#!/usr/bin/env bash

set -euo pipefail

source dev-container-features-test-lib

check "applySessionDir preserves unrelated settings" node --input-type=module <<'EOF'
import assert from "node:assert/strict";
import { applySessionDir } from "file:///usr/local/share/pi-coding-agent-feature/settings-helper.mjs";

const result = applySessionDir({ theme: "dark" }, "/mnt/pi-coding-agent-sessions");

assert.deepEqual(result.settings, {
  theme: "dark",
  sessionDir: "/mnt/pi-coding-agent-sessions",
});
assert.equal(result.overridden, false);
assert.equal(result.previousSessionDir, undefined);
EOF

check "configureSessionStorageFile writes and warns on override" node --input-type=module <<'EOF'
import assert from "node:assert/strict";
import { mkdtemp, readFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { configureSessionStorageFile } from "file:///usr/local/share/pi-coding-agent-feature/settings-helper.mjs";

const tempDir = await mkdtemp(join(tmpdir(), "pi-coding-agent-settings-"));
const settingsPath = join(tempDir, "settings.json");
const warnings = [];

await configureSessionStorageFile(settingsPath, "/mnt/pi-coding-agent-sessions", {
  mode: "bind",
  featureName: "pi-coding-agent",
  onWarn: (message) => warnings.push(message),
});

let written = JSON.parse(await readFile(settingsPath, "utf8"));
assert.equal(written.sessionDir, "/mnt/pi-coding-agent-sessions");
assert.deepEqual(warnings, []);

await configureSessionStorageFile(settingsPath, "/mnt/pi-coding-agent-sessions-2", {
  mode: "bind",
  featureName: "pi-coding-agent",
  onWarn: (message) => warnings.push(message),
});

written = JSON.parse(await readFile(settingsPath, "utf8"));
assert.equal(written.sessionDir, "/mnt/pi-coding-agent-sessions-2");
assert.match(warnings.at(-1), /overrides sessionDir/);
EOF

check "applySessionDir rejects non-object settings" node --input-type=module <<'EOF'
import assert from "node:assert/strict";
import { applySessionDir } from "file:///usr/local/share/pi-coding-agent-feature/settings-helper.mjs";

assert.throws(() => applySessionDir([], "/mnt/pi-coding-agent-sessions"), /JSON object/);
EOF

reportResults