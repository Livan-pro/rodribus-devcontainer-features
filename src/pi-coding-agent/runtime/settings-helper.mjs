import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

export function applySessionDir(settings, sessionDir) {
  if (settings === null || Array.isArray(settings) || typeof settings !== "object") {
    throw new Error("settings.json must contain a JSON object.");
  }

  const previousSessionDir = Object.prototype.hasOwnProperty.call(settings, "sessionDir")
    ? settings.sessionDir
    : undefined;

  return {
    previousSessionDir,
    overridden: previousSessionDir !== undefined && previousSessionDir !== sessionDir,
    settings: {
      ...settings,
      sessionDir,
    },
  };
}

export async function readSettingsFile(filePath) {
  try {
    const raw = await readFile(filePath, "utf8");
    if (raw.trim() === "") {
      return {};
    }

    return JSON.parse(raw);
  } catch (error) {
    if (error && error.code === "ENOENT") {
      return {};
    }

    throw error;
  }
}

export async function configureSessionStorageFile(
  filePath,
  sessionDir,
  { mode = "none", featureName = "pi-coding-agent", onWarn = () => {} } = {},
) {
  const currentSettings = await readSettingsFile(filePath);
  const result = applySessionDir(currentSettings, sessionDir);

  if (result.overridden) {
    onWarn(
      `${featureName}: warning: sessionPersistenceMode=${mode} overrides sessionDir='${result.previousSessionDir}' from settings.json.`,
    );
  }

  await mkdir(dirname(filePath), { recursive: true });
  await writeFile(filePath, `${JSON.stringify(result.settings, null, 2)}\n`);
  return result;
}

function parseArgs(argv) {
  const parsed = {};

  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (!token.startsWith("--")) {
      continue;
    }

    parsed[token.slice(2)] = argv[index + 1];
    index += 1;
  }

  return parsed;
}

export async function main(argv = process.argv.slice(2)) {
  const args = parseArgs(argv);

  if (!args.file || !args["session-dir"]) {
    throw new Error("Usage: settings-helper.mjs --file <path> --session-dir <path> [--mode <bind|volume>] [--feature-name <name>]");
  }

  await configureSessionStorageFile(args.file, args["session-dir"], {
    mode: args.mode ?? "none",
    featureName: args["feature-name"] ?? "pi-coding-agent",
    onWarn: (message) => {
      process.stderr.write(`${message}\n`);
    },
  });
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main().catch((error) => {
    process.stderr.write(`pi-coding-agent: warning: ${error.message}\n`);
    process.exit(1);
  });
}