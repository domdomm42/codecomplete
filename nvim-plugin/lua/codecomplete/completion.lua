local M = {}

local http = require('codecomplete.http')
local config = require('codecomplete.config')

-- State
local current_suggestion = nil
local suggestion_ns = vim.api.nvim_create_namespace('codecomplete_suggestions')
local debounce_timer = nil
local last_context = nil

local function clear_suggestion()
  if current_suggestion then
    local bufnr = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_clear_namespace(bufnr, suggestion_ns, 0, -1)
    current_suggestion = nil
  end
end

local function get_cursor_byte_position()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local line_num = cursor[1] - 1 -- Convert to 0-indexed
  local col = cursor[2]         -- Already 0-indexed

  -- Get all lines and join them like we do in get_completion_context
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local content = table.concat(lines, "\n")

  -- Build the position by reconstructing up to cursor
  local byte_pos = 0
  for i = 0, line_num - 1 do
    byte_pos = byte_pos + #lines[i + 1] + 1 -- +1 for \n (lines are 1-indexed)
  end

  -- Add column position on current line
  if lines[line_num + 1] then
    local line_before_cursor = string.sub(lines[line_num + 1], 1, col)
    byte_pos = byte_pos + #line_before_cursor
  end

  return byte_pos
end

local function get_completion_context()
  local bufnr = vim.api.nvim_get_current_buf()
  local filename = vim.api.nvim_buf_get_name(bufnr)
  local filetype = vim.bo[bufnr].filetype
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local content = table.concat(lines, "\n")
  local cursor_pos = get_cursor_byte_position()

  return {
    filename = filename,
    language = filetype,
    file_content = content,
    cursor_position = cursor_pos,
  }
end

local function display_suggestion(suggestion_text)
  clear_suggestion()

  if not suggestion_text or suggestion_text == "" then
    if config.options.debug then
      print("Empty suggestion received")
    end
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local line = cursor[1] - 1
  local col = cursor[2]

  -- Store the suggestion
  current_suggestion = suggestion_text

  if config.options.debug then
    print("Displaying suggestion: " .. suggestion_text:sub(1, 30) .. "...")
  end

  -- Split suggestion into lines
  local suggestion_lines = vim.split(suggestion_text, "\n", { plain = true })

  -- Display first line inline (after cursor)
  if #suggestion_lines > 0 and suggestion_lines[1] ~= "" then
    vim.api.nvim_buf_set_extmark(bufnr, suggestion_ns, line, col, {
      virt_text = { { suggestion_lines[1], "Comment" } },
      virt_text_pos = "inline",
      hl_mode = "combine",
    })
  end

  -- Display remaining lines below (as full lines)
  for i = 2, #suggestion_lines do
    if suggestion_lines[i] ~= "" then
      vim.api.nvim_buf_set_extmark(bufnr, suggestion_ns, line + i - 1, 0, {
        virt_lines = { { { suggestion_lines[i], "Comment" } } },
        hl_mode = "combine",
      })
    end
  end
end

local function request_completion()
  if not config.options.enabled then
    return
  end

  local context = get_completion_context()

  -- Don't request if context hasn't changed
  if last_context and vim.deep_equal(context, last_context) then
    return
  end

  last_context = context

  if config.options.debug then
    print("Requesting completion...")
  end

  http.request_completion(context, function(result, err)
    if err then
      if config.options.debug then
        print("Completion error: " .. err)
      end
      return
    end

    if result then
      display_suggestion(result)
    end
  end)
end

local function debounced_request()
  -- Cancel any pending request
  if debounce_timer then
    vim.fn.timer_stop(debounce_timer)
  end

  -- Clear current suggestion
  clear_suggestion()

  -- Schedule new request
  debounce_timer = vim.fn.timer_start(config.options.debounce_ms, function()
    request_completion()
    debounce_timer = nil
  end)
end

function M.accept_suggestion()
  if not current_suggestion then
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local line = cursor[1] - 1
  local col = cursor[2]

  -- Get current line
  local current_line = vim.api.nvim_buf_get_lines(bufnr, line, line + 1, false)[1] or ""

  -- Split suggestion into lines
  local suggestion_lines = vim.split(current_suggestion, "\n", { plain = true })

  if #suggestion_lines == 1 then
    -- Single line: insert at cursor
    local new_line = current_line:sub(1, col) .. suggestion_lines[1] .. current_line:sub(col + 1)
    vim.api.nvim_buf_set_lines(bufnr, line, line + 1, false, { new_line })
    vim.api.nvim_win_set_cursor(0, { line + 1, col + #suggestion_lines[1] })
  else
    -- Multiple lines: more complex insertion
    local before = current_line:sub(1, col)
    local after = current_line:sub(col + 1)

    local new_lines = {}
    table.insert(new_lines, before .. suggestion_lines[1])
    for i = 2, #suggestion_lines - 1 do
      table.insert(new_lines, suggestion_lines[i])
    end
    table.insert(new_lines, suggestion_lines[#suggestion_lines] .. after)

    vim.api.nvim_buf_set_lines(bufnr, line, line + 1, false, new_lines)
    vim.api.nvim_win_set_cursor(0, { line + #new_lines, #suggestion_lines[#suggestion_lines] })
  end

  clear_suggestion()
  last_context = nil
end

function M.setup_autocommands()
  local group = vim.api.nvim_create_augroup('CodeComplete', { clear = true })

  -- Trigger on text change in insert mode
  vim.api.nvim_create_autocmd({ 'TextChangedI' }, {
    group = group,
    callback = function()
      debounced_request()
    end,
  })

  -- Clear suggestions when leaving insert mode
  vim.api.nvim_create_autocmd({ 'InsertLeave' }, {
    group = group,
    callback = function()
      clear_suggestion()
      if debounce_timer then
        vim.fn.timer_stop(debounce_timer)
        debounce_timer = nil
      end
    end,
  })

  -- Clear suggestions when moving cursor
  vim.api.nvim_create_autocmd({ 'CursorMovedI' }, {
    group = group,
    callback = function()
      -- Only clear if we're not just typing (debounce will handle new request)
      if current_suggestion then
        clear_suggestion()
      end
    end,
  })
end

function M.enable()
  config.options.enabled = true
end

function M.disable()
  config.options.enabled = false
  clear_suggestion()
end

function M.toggle()
  if config.options.enabled then
    M.disable()
  else
    M.enable()
  end
end

return M
