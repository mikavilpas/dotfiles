import { homedir } from "node:os"
import { join } from "node:path"

import { defineConfig } from "cypress"

export default defineConfig({
  expose: {
    // the test environment overrides HOME, so tests that run mise need the
    // real data dir to find the installed tools
    MISE_DATA_DIR: process.env["MISE_DATA_DIR"] ?? join(homedir(), ".local", "share", "mise"),
  },
  e2e: {
    baseUrl: "http://localhost:3000",
    experimentalRunAllSpecs: true,
    retries: {
      runMode: 2,
      openMode: 0,
    },
  },
})
