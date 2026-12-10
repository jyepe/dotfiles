local M = {}

function M.apply_to_config(config)
	-- Top tab bar: hidden (tab pills styled in tab_bar.lua if re-enabled)
	config.enable_tab_bar = false
	config.use_fancy_tab_bar = false
	config.tab_bar_at_bottom = false
	config.hide_tab_bar_if_only_one_tab = false
	config.show_new_tab_button_in_tab_bar = false
	config.show_tab_index_in_tab_bar = false
	config.tab_max_width = 32

	-- Window & Backdrop
	config.window_decorations = "RESIZE"
	config.window_background_opacity = 0.95
	-- config.win32_system_backdrop = "Acrylic"
	config.window_padding = { left = 6, right = 6, top = 6, bottom = 6 }

	-- Initial size
	config.initial_cols = 120
	config.initial_rows = 30

	-- Scrollback
	config.scrollback_lines = 10000

	-- Shell
	-- Store-installed pwsh sits behind an execution alias; use its explicit path
	-- because WezTerm may not resolve the bare name and falls back to cmd.
	local localappdata = os.getenv("LOCALAPPDATA")
	if localappdata then
		config.default_prog = { localappdata .. "\\Microsoft\\WindowsApps\\pwsh.exe", "-NoLogo" }
	else
		config.default_prog = { "pwsh", "-NoLogo" }
	end
end

return M
