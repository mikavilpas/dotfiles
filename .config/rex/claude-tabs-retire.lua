-- Closes the tabs that claude-tab opens two minutes after their command ends,
-- as nvim-early-retirement closes buffers, and shows the minutes left in the
-- label. A tab that is the active tab of its session keeps its time from
-- starting. claude-tab starts this script with `rex do --all` when a command
-- ends, and the script stops when no finished tab is left.
local LABEL = "Claude: "

--- Seconds from the end of a command to the closing of its tab. A test can
--- shorten it, as in `rex do --all claude-tabs-retire.lua
--- retirement_age_seconds=10`.
---@type integer
local RETIREMENT_AGE_SECONDS = tonumber(
  rex.args and rex.args.retirement_age_seconds
) or (2 * 60)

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

--- Counts down and closes the finished tabs, schedules the next check for when
--- the first countdown changes, and stops this script when no finished tab is
--- left.
local function check()
  local now = os.time()
  ---@type table<string, true>
  local seen = {}
  local finished_tabs = 0
  ---@type integer?
  local seconds_to_next_change = nil
  local sessions = rex.call("session.list") or {}
  for _, session in ipairs(sessions.sessions or {}) do
    -- A script can only view and change the sessions it is attached to.
    pcall(rex.session.attach, { session_id = session.session_id })
    local view = rex.session.view({ session_id = session.session_id }) or {}
    for _, window in ipairs(view.windows or {}) do
      local id = window.window_id
      local label = window.label or ""
      if
        id
        and label:find(LABEL, 1, true)
        and has_ended(session.session_id, window)
      then
        seen[id] = true
        ---@type integer?
        local minutes_left = nil
        if id == view.active_window_id then
          idle_since[id] = nil
        else
          idle_since[id] = idle_since[id] or now
          local seconds_left = RETIREMENT_AGE_SECONDS - (now - idle_since[id])
          minutes_left = math.ceil(seconds_left / 60)
          -- The label changes when the seconds left reach the next whole
          -- minute below, and the tab closes when they reach zero.
          local seconds_to_change = seconds_left - (minutes_left - 1) * 60
          seconds_to_next_change = math.min(
            seconds_to_next_change or seconds_to_change,
            seconds_to_change
          )
        end

        if minutes_left ~= nil and minutes_left <= 0 then
          rex.session.close_window({
            session_id = session.session_id,
            window_id = id,
          })
          idle_since[id] = nil
        else
          finished_tabs = finished_tabs + 1
          local new_label = with_countdown(label, minutes_left)
          if new_label ~= label then
            rex.session.set_window_label({
              session_id = session.session_id,
              window_id = id,
              label = new_label,
            })
          end
        end
      end
    end
  end
  for id in pairs(idle_since) do
    if not seen[id] then
      idle_since[id] = nil
    end
  end

  if finished_tabs == 0 then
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
