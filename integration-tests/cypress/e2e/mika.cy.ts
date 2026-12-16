import assert from "assert"

import * as z from "zod"

describe("mika terminal application (personal application)", () => {
  it("provides tab completions for the commands", () => {
    cy.visit("/")
    cy.startTerminalApplication({
      // CI skips `mise activate fish` in config.fish, so activate it here: mise
      // provides the mika completions
      commandToRun: ["fish", "--init-command", "mise activate fish | source"],
      additionalEnvironmentVariables: {
        CI: "1", // skip fish config init (fnm, atuin, etc.) that isn't available in tests
        // The test directory is inside the dotfiles repo, so mise would also
        // load ~/dotfiles/.config/mise/config.toml as project config. Stop the
        // search at HOME (the test directory) so only the test config applies.
        MISE_CEILING_PATHS: "~",
        // test the mika built from this repo, not a released version
        MISE_MIKA_VERSION: `path:${z.string().parse(Cypress.expose("MIKA_CARGO_ROOT"))}`,
      },
      configureTerminal: t => {
        t.recipes.supportDA1()
      },
    }).then(t => {
      // the mika application should have been installed earlier in the build process
      t.runBlockingShellCommand({ command: "which mika" }).then(output => {
        assert(output.type === "success")
        expect(output.stdout).matches(/\/mika/)
      })

      // the shell should offer completions for the commands

      // sanity check - the shell should be able to offer completions for
      // builtin commands
      cy.typeIntoTerminal("git --{control+i}")
      cy.contains("--git-dir")
      cy.typeIntoTerminal("{control+u}") // clear the line
      cy.contains("--git-dir").should("not.exist")

      cy.typeIntoTerminal("mika {control+i}")
      cy.contains("branch-summary")
      cy.contains("summary")
      cy.contains("path")
      cy.contains("share-patch")

      // check mika mrs-summary
      cy.contains("mrs-summary")
      cy.typeIntoTerminal("mrs-summary -{control+i}")
      cy.contains("--format")
      cy.typeIntoTerminal("-format {control+i}")
      cy.contains("branches")
      cy.contains("links")
    })
  })
})
