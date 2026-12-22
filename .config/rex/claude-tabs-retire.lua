-- Closes the tabs that claude-tab opens two minutes after their command ends,
-- as nvim-early-retirement closes buffers, and shows the minutes left in the
-- label. claude-tab starts this script with `rex do --all` when a command
-- ends, and the script stops when no finished tab is left.
--
-- Rex does not tell which session the app shows, so the active tab of a session
-- may be one that I look at or one in a session I have left, as when it is the
-- last tab of a session whose Claude has ended. The active tab keeps its time
-- from starting for at most MAX_ACTIVE_SECONDS, and then counts down as any
-- other. Closing the last tab of a session closes the session.
local LABEL = "Claude: "

--- Seconds from the end of a command to the closing of its tab. A test can
--- shorten it, as in `rex do --all claude-tabs-retire.lua
--- retirement_age_seconds=10`.
---@type integer
local RETIREMENT_AGE_SECONDS = tonumber(
  rex.args and rex.args.retirement_age_seconds
) or (2 * 60)

--- Seconds that being the active tab of its session keeps a tab's time from
--- starting. A test can shorten it with max_active_seconds=N.
---@type integer
local MAX_ACTIVE_SECONDS = tonumber(rex.args and rex.args.max_active_seconds)
  or (10 * 60)

--- When each tab was first seen as the active tab, in seconds since the
--- epoch, by window ID.
---@type table<string, integer>
local active_since = {}

--- When each tab was first seen idle, in seconds since the epoch, by window ID.
---@type table<string, integer>
local idle_since = {}

--- The timer of the next check, when a countdown changes or a tab closes.
---@type RexTimer?
local next_check = nil

--- Whether every terminal in the window has ended its command.
---@param session_id string
---@param window RexOut_session_view_windows_item
---@return boolean
local function has_ended(session_id, window)
  for _, layer in ipairs(window.layers or {}) do
    for _, block in ipairs(layer.blocks or {}) do
      -- Without the session, the call looks for the block in the session of
      -- the terminal that started this script, and finds nothing in another
      -- session.
      local ok, process = pcall(
        rex.block.call,
        "com.superlogical.terminal",
        "process",
        { block_id = block.block_id, session_id = session_id }
      )
      if
        not ok
        or process == nil
        or process.child ~= nil
        or process.last_exit == nil
      then
        return false
      end
    end
  end
  return true
end

--- The label with the minutes left before the tab closes, such as
--- "🟢 2m Claude: npm test", or without them when `minutes` is nil. The
--- minutes go between claude-tab's mark for the result and the rest.
---@param label string
---@param minutes integer?
---@return string
local function with_countdown(label, minutes)
  local start = label:find(LABEL, 1, true)
  if not start then
    return label
  end
  local mark = (label:sub(1, start - 1):gsub("%d+m $", ""))
  local countdown = minutes and (minutes .. "m ") or ""
  return mark .. countdown .. label:sub(start)
end

--- The windows of a session that claude-tab opened and whose command has
--- ended.
---@param session_id string
---@param view RexOut_session_view
---@return RexOut_session_view_windows_item[]
local function finished_tabs(session_id, view)
  local tabs = {}
  for _, window in ipairs(view.windows or {}) do
    if
      window.window_id
      and (window.label or ""):find(LABEL, 1, true)
      and has_ended(session_id, window)
    then
      table.insert(tabs, window)
    end
  end
  return tabs
end

--- The smaller of two numbers, either of which may be nil.
---@param a number?
---@param b number?
---@return number?
local function min(a, b)
  if a == nil or b == nil then
    return a or b
  end
  return math.min(a, b)
end

--- Counts down the time of a finished tab. Returns the minutes left before it
--- closes, or nil while being the active tab keeps its time from starting, and
--- the seconds until that answer changes.
---@param id string
---@param is_active boolean
---@param now integer
---@return integer? minutes_left
---@return integer seconds_to_change
local function countdown(id, is_active, now)
  if is_active then
    active_since[id] = active_since[id] or now
  else
    active_since[id] = nil
  end
  local seconds_paused_left = active_since[id]
    and MAX_ACTIVE_SECONDS - (now - active_since[id])
  if seconds_paused_left and seconds_paused_left > 0 then
    idle_since[id] = nil
    return nil, seconds_paused_left
  end

  idle_since[id] = idle_since[id] or now
  local seconds_left = RETIREMENT_AGE_SECONDS - (now - idle_since[id])
  local minutes_left = math.ceil(seconds_left / 60)
  -- The label changes when the seconds left reach the next whole minute
  -- below, and the tab closes when they reach zero.
  return minutes_left, seconds_left - (minutes_left - 1) * 60
end

--- Closes a tab, or its session when it is the last window there, because Rex
--- keeps a session without windows.
---@param session_id string
---@param window_id string
---@param is_last boolean
local function close_tab(session_id, window_id, is_last)
  if is_last then
    rex.call("session.destroy", { session_id = session_id })
  else
    rex.session.close_window({ session_id = session_id, window_id = window_id })
  end
  idle_since[window_id] = nil
end

--- Shows the minutes left in the label of a tab, unless it shows them already.
---@param session_id string
---@param window RexOut_session_view_windows_item
---@param minutes integer?
local function show_countdown(session_id, window, minutes)
  local label = window.label or ""
  local new_label = with_countdown(label, minutes)
  if new_label ~= label then
    rex.session.set_window_label({
      session_id = session_id,
      window_id = window.window_id,
      label = new_label,
    })
  end
end

--- Counts down and closes the finished tabs of a session. Returns the number
--- of tabs left open and the seconds until the first countdown changes.
---@param session_id string
---@param now integer
---@param seen table<string, true> gets the ID of each finished tab
---@return integer open_tabs
---@return integer? seconds_to_next_change
local function check_session(session_id, now, seen)
  -- A script can only view and change the sessions it is attached to.
  pcall(rex.session.attach, { session_id = session_id })
  local view = rex.session.view({ session_id = session_id }) or {}
  local windows_left = #(view.windows or {})
  local open_tabs = 0
  ---@type integer?
  local seconds_to_next_change = nil

  for _, window in ipairs(finished_tabs(session_id, view)) do
    local id = window.window_id
    seen[id] = true
    local minutes_left, seconds_to_change =
      countdown(id, id == view.active_window_id, now)
    seconds_to_next_change = min(seconds_to_next_change, seconds_to_change)
    if minutes_left ~= nil and minutes_left <= 0 then
      windows_left = windows_left - 1
      close_tab(session_id, id, windows_left == 0)
    else
      open_tabs = open_tabs + 1
      show_countdown(session_id, window, minutes_left)
    end
  end
  return open_tabs, seconds_to_next_change
end

--- Removes the tabs that are no longer finished tabs from a table by window ID.
---@param by_id table<string, any>
---@param seen table<string, true>
local function forget_unseen(by_id, seen)
  for id in pairs(by_id) do
    if not seen[id] then
      by_id[id] = nil
    end
  end
end

--- Counts down and closes the finished tabs, schedules the next check for when
--- the first countdown changes, and stops this script when no finished tab is
--- left.
local function check()
  local now = os.time()
  ---@type table<string, true>
  local seen = {}
  local open_tabs = 0
  ---@type integer?
  local seconds_to_next_change = nil
  local sessions = rex.call("session.list") or {}
  for _, session in ipairs(sessions.sessions or {}) do
    local tabs, seconds = check_session(session.session_id, now, seen)
    open_tabs = open_tabs + tabs
    seconds_to_next_change = min(seconds_to_next_change, seconds)
  end
  forget_unseen(idle_since, seen)
  forget_unseen(active_since, seen)

  if open_tabs == 0 then
    rex.stop(0)
  end
  if next_check then
    next_check:cancel()
    next_check = nil
  end
  if seconds_to_next_change then
    next_check = rex.after(math.max(seconds_to_next_change, 1), check)
  end
end

check()

-- A command that ends and a tab that becomes active change what is counted
-- down, so they are checked at once.
rex.on("terminal.child_exited", check)
rex.on("active_window_changed", check)
