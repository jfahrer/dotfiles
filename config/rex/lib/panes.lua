-- Pane helpers in the style of tmux + smart-splits.nvim.
--
-- focus: when several panes border the current one in a direction, go to the one used
-- most recently, so ctrl+h then ctrl+l returns to the pane you came from. No wrapping.
-- resize: move the nearest border on that axis toward the direction.
local M = {}

local EPS = 1e-4
local mru, tick = {}, 0 -- block_id -> last time we saw it focused

local function touch(id)
	if id then
		tick = tick + 1
		mru[id] = tick
	end
end

-- Collect every tiled pane's rect ([x, y, w, h] fractions of the window).
local function leaves(node, out)
	if node.block_id then
		out[#out + 1] = { id = node.block_id, r = node.rect }
	elseif node.split then
		leaves(node.split.before, out)
		leaves(node.split.after, out)
	end
	return out
end

local function first_leaf(node)
	while node.split do
		node = node.split.before
	end
	return node.block_id
end

-- How much a and b overlap on the span [start, start+len); <= 0 means not at all.
local function overlap(a0, al, b0, bl)
	return math.min(a0 + al, b0 + bl) - math.max(a0, b0)
end

-- Is c directly next to r in direction dir? Returns the shared edge length.
local function adjacent(r, c, dir)
	local touching
	if dir == "left" then
		touching = math.abs(c[1] + c[3] - r[1]) < EPS
	elseif dir == "right" then
		touching = math.abs(r[1] + r[3] - c[1]) < EPS
	elseif dir == "up" then
		touching = math.abs(c[2] + c[4] - r[2]) < EPS
	else
		touching = math.abs(r[2] + r[4] - c[2]) < EPS
	end
	if not touching then
		return nil
	end
	local o
	if dir == "left" or dir == "right" then
		o = overlap(r[2], r[4], c[2], c[4])
	else
		o = overlap(r[1], r[3], c[1], c[3])
	end
	if o > EPS then
		return o
	end
	return nil
end

-- The session view, the focused pane, and (when it is tiled) all tiled panes, the
-- focused pane's entry among them, and the layout tree.
local function focused_layout()
	local view = rex.session.view({})
	local win
	for _, w in ipairs(view and view.windows or {}) do
		if w.window_id == view.active_window_id then
			win = w
		end
	end
	local cur = win and win.focused_block_id
	for _, layer in ipairs(win and win.layers or {}) do
		if layer.kind == "tiled" and layer.layout then
			local ls = leaves(layer.layout, {})
			for _, p in ipairs(ls) do
				if p.id == cur then
					return view, cur, ls, p, layer.layout
				end
			end
		end
	end
	return view, cur
end

-- Move focus one pane in dir. Returns true if focus moved.
function M.focus(dir)
	local view, cur, panes, here = focused_layout()
	touch(cur)

	-- Floating or zoomed pane: let Rex decide.
	if not here or view.zoomed_block_id or view.tiled_zoomed_block_id then
		rex.session.focus_direction({ direction = dir, wrap = false })
		return true
	end

	local best, best_rank
	for _, p in ipairs(panes) do
		if p.id ~= cur then
			local o = adjacent(here.r, p.r, dir)
			if o then
				-- Most recently used first, then the longest shared edge, then top/left.
				local rank = { mru[p.id] or 0, o, -(p.r[2] + p.r[1]) }
				local better = not best_rank
				if not better then
					for i = 1, 3 do
						if rank[i] ~= best_rank[i] then
							better = rank[i] > best_rank[i]
							break
						end
					end
				end
				if better then
					best, best_rank = p.id, rank
				end
			end
		end
	end

	if not best then
		return false
	end
	rex.session.focus_block({ block_id = best })
	touch(best)
	return true
end

-- Move the nearest border on dir's axis toward dir by step (a fraction of that
-- split). Returns true if a border moved.
function M.resize(dir, step)
	local view, cur, _, here, root = focused_layout()
	if not here then
		return false
	end
	local want = (dir == "left" or dir == "right") and "horizontal" or "vertical"
	-- Walk from the root to the pane, remembering the deepest split on this axis.
	local node, found = root, nil
	while node.split do
		local sp = node.split
		local in_before = false
		for _, p in ipairs(leaves(sp.before, {})) do
			if p.id == cur then
				in_before = true
			end
		end
		if sp.direction == want then
			found = sp
		end
		node = in_before and sp.before or sp.after
	end
	if not found then
		return false
	end
	local delta = (dir == "left" or dir == "up") and -step or step
	local ratio = math.max(0.05, math.min(0.95, (found.ratio or 0.5) + delta))
	local _, err = rex.call("session.resize_pane", {
		session_id = view.session_id,
		direction = want,
		ratio = ratio,
		before_block_id = first_leaf(found.before),
		after_block_id = first_leaf(found.after),
	})
	if err ~= nil then
		error(err, 0)
	end
	return true
end

-- Is nvim the foreground program of the focused pane?
function M.nvim_focused(ctx)
	local view = rex.session.view({})
	local id = ctx.block_id
	for _, w in ipairs(view and view.windows or {}) do
		if w.window_id == view.active_window_id then
			id = w.focused_block_id or id
		end
	end
	local ok, res = pcall(rex.block.call, "com.superlogical.terminal", "process", { block_id = id })
	local name = ok and res and res.foreground and res.foreground.name or ""
	return name == "nvim"
end

return M
