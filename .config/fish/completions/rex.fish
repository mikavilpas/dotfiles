# Fish loads this file the first time it completes rex. Rex prints its own
# completion script, so the completions always match the installed Rex. mise's
# [completions] cannot do this, because Rex is a Homebrew cask and not a mise
# tool.
rex completion fish | source
