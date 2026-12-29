import packageConfig from "@mikavilpas/oxfmt-config"
import { defineConfig } from "oxfmt"

export default defineConfig({
  ...packageConfig,
  ignorePatterns: [
    "integration-tests/dist/",
    "pnpm-lock.yaml",
    "mise.lock",
    ".config/mise/locks",
    ".mise/locks",
    ".repro",
    "CHANGELOG.md",

    // mise fmt handles these
    "mise.toml",
    ".config/mise/config.toml",
    "scripts/.mise.toml",
    "integration-tests/test-environment/.config/mise/config.toml",
  ],
})
