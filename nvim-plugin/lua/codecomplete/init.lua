local M = {}

local config = require('codecomplete.config')
local completion = require('codecomplete.completion')

function M.setup(opts)
	-- Setup configuration
	config.setup(opts)

	-- Setup autocommands for automatic triggering
	completion.setup_autocommands()

	-- Setup keybinding for accepting suggestions
	vim.keymap.set('i', config.options.accept_key, function()
		completion.accept_suggestion()
	end, { noremap = true, silent = true, desc = "Accept AI completion" })

	-- Create user commands
	vim.api.nvim_create_user_command('CodeCompleteEnable', function()
		completion.enable()
		print("CodeComplete enabled")
	end, {})

	vim.api.nvim_create_user_command('CodeCompleteDisable', function()
		completion.disable()
		print("CodeComplete disabled")
	end, {})

	vim.api.nvim_create_user_command('CodeCompleteToggle', function()
		completion.toggle()
		if config.options.enabled then
			print("CodeComplete enabled")
		else
			print("CodeComplete disabled")
		end
	end, {})
end

return M
