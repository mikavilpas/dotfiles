import { homedir } from "node:os"
import { join } from "node:path"

import { defineConfig } from "cypress"

export default defineConfig({
  expose: {
    // `cargo install --path scripts/` puts the mika under test here. The test
    // environment overrides HOME, so the path is resolved outside of it.
    MIKA_CARGO_ROOT: process.env["CARGO_HOME"] ?? join(homedir(), ".cargo"),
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
