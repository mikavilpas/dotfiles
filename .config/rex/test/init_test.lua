-- Tests for the hint keys of ../init.lua. They load init.lua in Rex's own Lua,
-- record its key bindings, and give each hint key's patterns to the offline
-- matcher of rex-fingers. Run them with:
--   rex do .config/rex/test/init_test.lua

local here = debug.getinfo(1, "S").source:gsub("^@", "")
local root = here:match("^(.*)/test/[^/]*$") or "."

local bindings = {}
rex.bind = function(key, action, args)
  bindings[key] = { action = action, args = args }
end

-- Record the options of init.lua's setup call, the program and the extra
-- patterns that every key gets, instead of running the plugin.
local fingers_options = {}
local real_dofile = dofile
dofile = function(path)
  if path:match("/rex%-fingers/init%.lua$") then
    return {
      setup = function(options)
        fingers_options = options
      end,
    }
  end
  return real_dofile(path)
end
dofile(root .. "/init.lua")
dofile = real_dofile

local failed, passed = 0, 0

local function eq(name, got, want)
  if got == want then
    passed = passed + 1
  else
    failed = failed + 1
    print(
      ("FAIL %s\n  got:  %s\n  want: %s"):format(
        name,
        tostring(got),
        tostring(want)
      )
    )
  end
end

--- What the hint key would hint on a screen that shows `text`, joined with " | ".
local function hints(key, text)
  local binding = bindings[key]
  if not binding then
    return "no binding for " .. key
  end
  local screen = os.tmpname()
  local file = assert(io.open(screen, "w"))
  file:write(text .. "\r\n")
  file:close()
  -- matches deletes the screen file after reading it.
  local command = {
    fingers_options.binary,
    "matches",
    "--vt-file",
    screen,
    "--rows",
    "3",
    "--patterns",
    binding.args and binding.args.patterns or "",
  }
  for _, pattern in ipairs(fingers_options.extra or {}) do
    command[#command + 1] = "--extra"
    command[#command + 1] = pattern
  end
  local result = rex.exec(command)
  if not result or not result.ok then
    return "rex-fingers failed: "
      .. (result and result.stderr or "it did not run")
  end
  return table.concat(rex.json.decode(result.stdout).matches, " | ")
end

local screen =
  "see src/upload/retry.rs:42:17 and https://example.com/x sha 3f2a9c1d [docs](https://x.io/y)"

eq(
  "cmd+a>o hints only URLs, also the URL of a markdown link",
  hints("cmd+a>o", screen),
  "https://example.com/x | https://x.io/y"
)

eq(
  "cmd+a>y hints a path with its line and column, and every word",
  hints("cmd+a>y", "see src/upload/retry.rs:42:17 here"),
  "src/upload/retry.rs:42:17 | see | here"
)

eq(
  "cmd+a>y hints a file name and an identifier",
  hints("cmd+a>y", "useAuthToken in README.md"),
  "useAuthToken | in | README.md"
)

eq(
  "cmd+a>y hints a path after file://",
  hints("cmd+a>y", "at file:///Users/me/@project/index.js:563:22'"),
  "/Users/me/@project/index.js:563:22 | at | file"
)

-- The example in the comments of ../rex-fingers-words. Keep the two the same.
local documented_screen = "useAuthToken in src/a.ts:4:2 https://x.io/y"

eq(
  "cmd+a>y hints the documented example of rex-fingers-words",
  hints("cmd+a>y", documented_screen),
  "src/a.ts:4:2 | /x.io/y | useAuthToken | in | https"
)

eq(
  "cmd+a>o hints the documented example of rex-fingers-words",
  hints("cmd+a>o", documented_screen),
  "https://x.io/y"
)

print(("%d passed, %d failed"):format(passed, failed))
if failed > 0 then
  rex.stop(1)
end
