-- smart-splits.nvim backend for the Rex terminal multiplexer.
-- At the edge of nvim's own windows, ctrl+h/j/k/l and alt+h/j/k/l hand over to Rex
-- through the pane_focus and pane_resize_border actions in ~/.config/rex/init.lua.
-- Rex sends those keys to nvim when nvim is the focused pane's foreground process.

local function rex(args)
  local bin = vim.env.REX_BIN_DIR and (vim.env.REX_BIN_DIR .. '/rex') or 'rex'
  local cmd = { bin }
  vim.list_extend(cmd, args)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true }):wait(2000)
  end)
  if not ok or not res or res.code ~= 0 then
    return nil
  end
  return vim.trim(res.stdout or '')
end

local function decode(out)
  if not out or out == '' then
    return nil
  end
  local ok, v = pcall(vim.json.decode, out)
  return ok and v or nil
end

---@type SmartSplitsMultiplexer
local M = {} ---@diagnostic disable-line: missing-fields

M.type = 'rex'

function M.current_pane_id()
  return decode(rex({
    'do',
    '-e',
    [[local v = rex.session.view{}
      for _, w in ipairs(v and v.windows or {}) do
        if w.window_id == v.active_window_id then return w.focused_block_id end
      end]],
  }))
end

function M.is_in_session()
  return vim.env.REX_BLOCK ~= nil
end

-- Rex's pane_focus stops at the edge by itself, so let next_pane find out.
function M.current_pane_at_edge(_)
  return false
end

function M.current_pane_is_zoomed()
  return false
end

function M.next_pane(direction)
  local res = decode(rex({ 'do', 'pane_focus', 'direction=' .. direction }))
  return res ~= nil and res.moved == true
end

-- amount is in cells; Rex moves the border by 5% of the split, like alt+h/j/k/l.
function M.resize_pane(direction, _)
  local res = decode(rex({ 'do', 'pane_resize_border', 'direction=' .. direction }))
  return res ~= nil and res.resized == true
end

function M.split_pane(_, _)
  return false
end

function M.update_mux_layout_details() end

return M
