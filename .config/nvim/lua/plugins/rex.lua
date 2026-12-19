---@module "lazy"

---@type LazySpec
return {
  {
    -- The Rex configuration runs the program through
    -- ~/.config/rex/rex-fingers-words. After an update, run `mise run
    -- test-rex` in the dotfiles to test the hint keys.
    "xeind/rex-fingers",
    lazy = true,
    version = "*",
    -- Build the program from the reviewed source, not a downloaded release.
    build = "go build -o bin/rex-fingers .",
  },
  { "Yahddyyp/rex", name = "catppuccin-rex", lazy = true },
}
