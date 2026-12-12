-- Migrated from ~/.tmux.conf (prefix ctrl+space) and ~/.config/ghostty/config.
-- Keys and actions live here; the helpers behind them are in lib/.
local tabs = require("lib.tabs")
local panes = require("lib.panes")
local theme = require("lib.theme")
local sessions = require("lib.sessions")

-- ~/.tmux.conf:9 bind-key -r C-Space send-prefix
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })

-- Tabs, kept inside the current session like tmux windows (client.tab.next/previous
-- run on into other sessions).

-- ~/.tmux.conf:37-40 next/previous window, wrapping around.
rex.action({
	name = "tab_next_in_session",
	title = "Next Tab in Session",
	run = function(ctx, args)
		tabs.cycle(1)
	end,
})
rex.action({
	name = "tab_previous_in_session",
	title = "Previous Tab in Session",
	run = function(ctx, args)
		tabs.cycle(-1)
	end,
})
rex.bind("ctrl+space>j", "tab_next_in_session")
rex.bind("ctrl+space>ctrl+j", "tab_next_in_session")
rex.bind("ctrl+space>k", "tab_previous_in_session")
rex.bind("ctrl+space>ctrl+k", "tab_previous_in_session")

-- tmux's prefix 1..9 (base-index 1): go to that tab of the current session.
rex.action({
	name = "tab_goto_in_session",
	title = "Go to Tab in Session",
	args = { index = "number" },
	run = function(ctx, args)
		tabs.jump(args.index)
	end,
})
for i = 1, 9 do
	rex.bind("ctrl+space>" .. i, "tab_goto_in_session", { index = i })
end

-- prefix l / C-l: tmux's last-window, toggling between this tab and the previous one.
rex.action({
	name = "tab_last_in_session",
	title = "Last Tab in Session",
	run = function(ctx, args)
		tabs.last()
	end,
})
rex.bind("ctrl+space>l", "tab_last_in_session")
rex.bind("ctrl+space>ctrl+l", "tab_last_in_session")

-- Panes.
--
--   cmd+enter         split, down first (right once the pane is very wide)
--   cmd+i             split down
--   cmd+shift+i       open the runner (a shell along the bottom of the tab) or focus it
--   cmd+o             split right
--   cmd+shift+o       rotate the split (stacked <-> side by side)
--   cmd+'             runner, zoomed; from the zoomed runner, back to the previous pane
--   ctrl+h/j/k/l      focus (with memory, no wrapping; passes through to nvim)
--   cmd+shift+h/j/k/l move the pane
--   alt+h/j/k/l       resize (passes through to nvim)
--   cmd+b             move the pane to a new tab (tmux break-pane)

-- Splitting.
rex.action({
	name = "pane_split_smart",
	title = "Split Pane (Down First)",
	run = function(ctx, args)
		panes.split_smart(ctx, 2) -- right only when more than 2x as wide as tall
	end,
})
rex.action({
	name = "runner_open",
	title = "Open Runner",
	run = function(ctx, args)
		panes.runner_open(ctx)
	end,
})
rex.action({
	name = "runner_toggle",
	title = "Focus Runner",
	run = function(ctx, args)
		panes.runner_toggle(ctx)
	end,
})
rex.bind("cmd+enter", "pane_split_smart") -- replaces Rex's Best Fit (right first)
rex.bind("cmd+i", "pane.split", { direction = "down" })
rex.bind("cmd+shift+i", "runner_open")
rex.bind("cmd+o", "pane.split", { direction = "right" })

rex.action({
	name = "pane_rotate",
	title = "Rotate Split",
	run = function(ctx, args)
		return { rotated = panes.rotate() }
	end,
})
rex.bind("cmd+shift+o", "pane_rotate")

rex.bind("cmd+'", "runner_toggle")

-- Focus, move, resize (~/.tmux.conf:112-124 smart-splits, no prefix). When nvim is the
-- focused program, ctrl/alt+h/j/k/l go to nvim, and smart-splits.nvim hands them back
-- at the edge of nvim's own windows through the pane_focus / pane_resize_border
-- actions below (~/.config/nvim/lua/smart-splits/mux/rex.lua).
local DIRS = { h = "left", j = "down", k = "up", l = "right" }
for key, dir in pairs(DIRS) do
	rex.bind("ctrl+" .. key, function(ctx, ev)
		if panes.nvim_focused(ctx) then
			return false
		end
		panes.focus(dir)
		return true
	end)
	rex.bind("cmd+shift+" .. key, "pane.move." .. dir)
	rex.bind("alt+" .. key, function(ctx, ev)
		if panes.nvim_focused(ctx) then
			return false
		end
		panes.resize(dir, 0.05)
		return true
	end)
end

-- ~/.tmux.conf:87 break-pane -d
rex.bind("cmd+b", "pane.move_to_new_tab")

rex.action({
	name = "pane_focus",
	title = "Focus Pane (with memory)",
	args = { direction = "string" },
	run = function(ctx, args)
		return { moved = panes.focus(args.direction) }
	end,
})
rex.action({
	name = "pane_resize_border",
	title = "Resize Pane Border",
	args = { direction = "string", step = "number?" },
	run = function(ctx, args)
		return { resized = panes.resize(args.direction, args.step or 0.05) }
	end,
})

-- cmd+f: copy mode with a search prompt, searching up from the bottom (like tmux's
-- prefix [ then ?). n / N repeat the search up / down. Replaces Rex's Find… bar.
rex.action({
	name = "copy_mode_search",
	title = "Search in Copy Mode",
	run = function(ctx, args)
		rex.client.queue("pane.copy_mode.enter")
		rex.client.queue("pane.copy_mode.search", { direction = "backward" })
	end,
})
rex.bind("cmd+f", "copy_mode_search")

-- Theme: same as ~/bin/tt (lib/theme.lua).
rex.action({
	name = "theme_toggle",
	title = "Toggle Theme",
	run = function(ctx, args)
		theme.toggle()
	end,
})
rex.bind("ctrl+space>t", "theme_toggle")

-- Sessions.

-- cmd+j: fzf directory picker that opens or creates a session (lib/sessions.lua).
rex.action({
	name = "session_from_dir",
	title = "Open Session for Directory",
	run = function(ctx, args)
		sessions.pick_dir()
	end,
})
rex.bind("cmd+j", "session_from_dir")

-- cmd+[ / cmd+]: previous / next session in the sidebar.
rex.bind("cmd+[", "session.previous")
rex.bind("cmd+]", "session.next")
