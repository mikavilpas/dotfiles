; extends

; Highlight the scripts in mise `run` and tool `postinstall` keys, using the
; shell (or the shebang's language) of the script.
; https://mise.jdx.dev/mise-cookbook/neovim.html
;
; The `is-mise?` predicate is defined in lua/plugins/nvim-treesitter.lua

; Multiline script with an `env` shebang
(pair
  (bare_key) @key (#any-of? @key "run" "postinstall")
  [
    (string) @injection.content @injection.language ; run = "..."
    (array (string) @injection.content @injection.language) ; run = ["...", ...]
  ]

  (#is-mise?)
  (#match? @injection.language "^['\"]{3}\\_s*#!(/[^/ \t\n]+)+/env\\s+\\w+") ; multiline shebang using env
  (#gsub! @injection.language "^.*#!/.*/env%s+([^%s]+).*" "%1") ; extract lang
  (#offset! @injection.content 0 3 0 -3) ; rm quotes
)

; Multiline script with a direct shebang
(pair
  (bare_key) @key (#any-of? @key "run" "postinstall")
  [
    (string) @injection.content @injection.language
    (array (string) @injection.content @injection.language)
  ]

  (#is-mise?)
  (#match? @injection.language "^['\"]{3}\\_s*#!(/[^/ \t\n]+)+([ \t]+-[^\n]*)?[ \t]*\n") ; multiline shebang, optional flags
  (#gsub! @injection.language "^.*#!/[^%s]+/([^%s]+).*" "%1") ; extract lang
  (#offset! @injection.content 0 3 0 -3) ; rm quotes
)

; Multiline script without a shebang
(pair
  (bare_key) @key (#any-of? @key "run" "postinstall")
  [
    (string) @injection.content
    (array (string) @injection.content)
  ]

  (#is-mise?)
  (#match? @injection.content "^['\"]{3}") ; multiline
  (#not-match? @injection.content "^['\"]{3}\\_s*#!") ; no shebang
  (#offset! @injection.content 0 3 0 -3) ; rm quotes
  (#set! injection.language "sh") ; mise's default inline shell
)

; Single-line command
(pair
  (bare_key) @key (#any-of? @key "run" "postinstall")
  [
    (string) @injection.content
    (array (string) @injection.content)
  ]

  (#is-mise?)
  (#not-match? @injection.content "^['\"]{3}") ; not multiline
  (#offset! @injection.content 0 1 0 -1) ; rm quotes
  (#set! injection.language "sh") ; mise's default inline shell
)
