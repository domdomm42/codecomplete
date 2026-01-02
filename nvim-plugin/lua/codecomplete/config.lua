local M = {}

M.defaults = {
	backend_url = "http://localhost:8000/complete",
	debounce_ms = 300,
	accept_key = "<C-j>",
	enabled = true,
	debug = false,
}

M.options = {}

function M.setup(opts)
	M.options = vim.tbl_deep_extend("force", M.defaults, opts or {})
end

-- Initialize with defaults
M.setup()

return M
