-- Tab (window) helpers that stay inside the current session, like tmux windows.
-- The app keeps its own selected tab, so after moving the session's active window,
-- ask the client that pressed the key to show that tab too (session.select).
local M = {}

local function current_view()
	local view, err = rex.session.view({})
	if not view then
		error(err, 0)
	end
	return view
end

local function show_window(view, target)
	local _, ferr = rex.session.focus_window({ window_id = target })
	if ferr ~= nil then
		error(ferr, 0)
	end
	rex.client.queue("session.select", { session_id = view.session_id, window_id = target })
end

-- Next (step 1) or previous (step -1) tab, wrapping like tmux's next-window.
function M.cycle(step)
	local view = current_view()
	local ws = view.windows or {}
	if #ws < 2 then
		return
	end
	local cur = 1
	for i, w in ipairs(ws) do
		if w.window_id == view.active_window_id then
			cur = i
		end
	end
	show_window(view, ws[(cur - 1 + step) % #ws + 1].window_id)
end

-- Tab number index (1-based; negative counts from the end).
function M.jump(index)
	local view = current_view()
	local ws = view.windows or {}
	local i = math.floor(tonumber(index) or 1)
	if i < 0 then
		i = #ws + 1 + i
	end
	if ws[i] then
		show_window(view, ws[i].window_id)
	end
end

-- tmux's last-window: the tab you were in before this one (focus history).
function M.last()
	local view = current_view()
	local res, herr = rex.call("focus_history.reverse", {
		session_id = view.session_id,
		not_window_id = view.active_window_id,
	})
	if not res then
		error(herr, 0)
	end
	if res.reversed and res.window_id then
		rex.client.queue("session.select", { session_id = view.session_id, window_id = res.window_id })
	end
end

return M
