local M = {}

local function make_request_curl(url, payload, callback)
	local json_payload = vim.fn.json_encode(payload)
	local temp_file = vim.fn.tempname()
	vim.fn.writefile({json_payload}, temp_file)

	local cmd = string.format(
		'curl -s -X POST "%s" -H "Content-Type: application/json" -d @%s',
		url,
		temp_file
	)

	local stdout_data = {}

	vim.fn.jobstart(cmd, {
		on_stdout = function(_, data)
			if data then
				for _, line in ipairs(data) do
					if line ~= "" then
						table.insert(stdout_data, line)
					end
				end
			end
		end,
		on_exit = function(_, code)
			vim.fn.delete(temp_file)

			if code ~= 0 then
				callback(nil, "Request failed with code: " .. code)
				return
			end

			local response = table.concat(stdout_data, "")

			if not response or response == "" then
				callback(nil, "Empty response")
				return
			end

			-- Debug: print raw response
			local config = require('codecomplete.config')
			if config.options.debug then
				print("Raw response: " .. response:sub(1, 100))
			end

			local ok, result = pcall(vim.fn.json_decode, response)
			if not ok then
				if config.options.debug then
					print("JSON parse error: " .. tostring(result))
					print("Response was: " .. response:sub(1, 200))
				end
				callback(nil, "Failed to parse JSON response")
				return
			end

			callback(result, nil)
		end,
		stdout_buffered = true,
	})
end

local function make_request_system(url, payload, callback)
	local json_payload = vim.fn.json_encode(payload)

	vim.system(
		{'curl', '-s', '-X', 'POST', url, '-H', 'Content-Type: application/json', '-d', json_payload},
		{ text = true },
		function(result)
			if result.code ~= 0 then
				callback(nil, "Request failed: " .. (result.stderr or "unknown error"))
				return
			end

			local config = require('codecomplete.config')
			if config.options.debug then
				print("Raw response (vim.system): " .. (result.stdout or "nil"):sub(1, 100))
			end

			local ok, parsed = pcall(vim.fn.json_decode, result.stdout)
			if not ok then
				if config.options.debug then
					print("JSON parse error: " .. tostring(parsed))
					print("Response was: " .. (result.stdout or "nil"):sub(1, 200))
				end
				callback(nil, "Failed to parse JSON response")
				return
			end

			callback(parsed, nil)
		end
	)
end

function M.request_completion(context, callback)
	local config = require('codecomplete.config')
	local url = config.options.backend_url

	local payload = {
		Filename = context.filename,
		Language = context.language,
		FileContent = context.file_content,
		CursorPosition = context.cursor_position,
	}

	-- Use vim.system if available (Neovim 0.10+), otherwise fall back to jobstart
	if vim.system then
		make_request_system(url, payload, callback)
	else
		make_request_curl(url, payload, callback)
	end
end

return M
