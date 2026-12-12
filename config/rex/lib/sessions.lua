-- Session helpers.
local M = {}

-- fzf over the directories in $WS and ~ in a floating terminal, then switch to the
-- session named after the chosen directory, creating it there if needed (like the old
-- tmux prefix K with `tat`). The work is done by ~/.config/rex/session-picker.
function M.pick_dir()
	local _, err = rex.session.new_layer({
		bounds = { 0.15, 0.1, 0.7, 0.6 },
		focus = true,
		layout = {
			block = {
				flavor = "com.superlogical.terminal.shell",
				label = "session picker",
				options = { command = { os.getenv("HOME") .. "/.config/rex/session-picker" } },
			},
		},
	})
	if err ~= nil then
		error(err, 0)
	end
end

return M
