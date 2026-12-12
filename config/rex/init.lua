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

-- ~/.tmux.conf:47-50 splits
rex.bind("ctrl+space>n", "pane.split", { direction = "down" })
rex.bind("ctrl+space>ctrl+n", "pane.split", { direction = "down" })
rex.bind("ctrl+space>v", "pane.split", { direction = "right" })
rex.bind("ctrl+space>ctrl+v", "pane.split", { direction = "right" })

-- ~/.tmux.conf:87 break-pane -d
rex.bind("ctrl+space>b", "pane.move_to_new_tab")

-- ~/.tmux.conf:112-124 smart-splits: ctrl+h/j/k/l focus (with memory, no wrapping) and
-- alt+h/j/k/l resize, no prefix. When nvim is the focused program the keys go to nvim,
-- and smart-splits.nvim hands them back at the edge of nvim's own windows through the
-- pane_focus / pane_resize_border actions (~/.config/nvim/lua/smart-splits/mux/rex.lua).
local DIRS = { h = "left", j = "down", k = "up", l = "right" }
for key, dir in pairs(DIRS) do
	rex.bind("ctrl+" .. key, function(ctx, ev)
		if panes.nvim_focused(ctx) then
			return false
		end
		panes.focus(dir)
		return true
	end)
	rex.bind("alt+" .. key, function(ctx, ev)
		if panes.nvim_focused(ctx) then
			return false
		end
		panes.resize(dir, 0.05)
		return true
	end)
	-- ctrl+shift+h/j/k/l: move the focused pane.
	rex.bind("ctrl+shift+" .. key, "pane.move." .. dir)
end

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
