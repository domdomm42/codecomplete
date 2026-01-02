# Setup & Debugging Guide

## Fixed Issues

1. **Reduced console output** - Backend now only shows first 50 chars of completions
2. **Improved AI prompt** - Now requests only 1-3 lines like Cursor Tab
3. **Response cleaning** - Strips markdown and extra formatting
4. **Better ghost text** - Changed to `inline` positioning for better visibility

## Quick Start

### 1. Test the Backend

```bash
# Start the backend
cd /home/oudom/personal-projects/codecomplete
go run main.go
```

In another terminal:
```bash
# Test it works
chmod +x test_backend.sh
./test_backend.sh
```

You should see a short completion like `a + b` (not the entire code).

### 2. Install the Plugin

Add to your Neovim config (e.g., `~/.config/nvim/init.lua` or with lazy.nvim):

```lua
-- Option 1: Direct in init.lua
require('codecomplete').setup({
  debug = true,  -- Enable to see what's happening
})

-- Option 2: With lazy.nvim (add to your plugins)
{
  dir = "/home/oudom/personal-projects/codecomplete/nvim-plugin",
  config = function()
    require('codecomplete').setup({
      debug = true,  -- Enable debugging
    })
  end
}
```

### 3. Test in Neovim

1. Restart Neovim: `:qa` then reopen
2. Check plugin loaded: `:lua print(require('codecomplete'))`
3. Create a test file:
   ```
   :e test.go
   ```
4. Type some code in INSERT mode:
   ```go
   package main

   func add(a, b int) int {
       return
   ```
5. **Wait 300ms** - You should see grey ghost text suggesting `a + b`
6. Press **Ctrl+J** to accept

## Debugging Steps

### Plugin Not Loading

Check if it's loaded:
```vim
:lua print(vim.inspect(require('codecomplete')))
```

If error, check your plugin path is correct.

### No Ghost Text Appearing

1. **Enable debug mode:**
   ```lua
   require('codecomplete').setup({ debug = true })
   ```

2. **Watch for messages** when typing in INSERT mode:
   - Should see "Requesting completion..."
   - Should see "Displaying suggestion: ..."

3. **Check the backend is running:**
   ```bash
   curl http://localhost:8000/complete -d '{"Filename":"test.go","Language":"go","FileContent":"package main\n\nfunc test() {\n\t","CursorPosition":30}'
   ```

4. **Try manual trigger:** Add this to test:
   ```vim
   :lua require('codecomplete.completion').request_completion()
   ```

### Ghost Text Not Visible

The text appears in grey (Comment highlight). To make it more visible:

```lua
-- Add to your config after setup
vim.api.nvim_set_hl(0, 'Comment', { fg = '#6b7280', italic = true })
```

Or use a different highlight group:
```lua
-- In nvim-plugin/lua/codecomplete/completion.lua, replace "Comment" with:
vim.api.nvim_set_hl(0, 'CodeCompleteSuggestion', { fg = '#808080', italic = true })
-- Then use "CodeCompleteSuggestion" instead of "Comment" in display_suggestion
```

### Backend Returning Too Much

Check the logs when backend runs. Should see:
```
Completion sent: a + b...
```

Not:
```
Completion sent: package main\n\nimport "fmt"\n\nfunc add...
```

If still too verbose, the AI might not be following instructions. Try:
- Using a different model
- Adjusting the prompt temperature (add to ChatRequest in main.go)

## Commands

- `:CodeCompleteToggle` - Turn on/off
- `:CodeCompleteEnable` - Turn on
- `:CodeCompleteDisable` - Turn off

## Configuration Options

```lua
require('codecomplete').setup({
  backend_url = "http://localhost:8000/complete",
  debounce_ms = 300,        -- Lower = faster, higher = less API calls
  accept_key = "<C-j>",     -- Change to "<Tab>" if you prefer
  enabled = true,
  debug = false,            -- Set true to see what's happening
})
```

## Common Issues

1. **Ghost text disappears immediately** - This is the debounce clearing it. It will reappear after 300ms of no typing.

2. **Completions are slow** - Reduce debounce_ms or check your backend/API latency

3. **Keybinding not working** - Make sure Ctrl+J isn't bound to something else:
   ```vim
   :verbose imap <C-j>
   ```

4. **Works but suggestions are bad** - Adjust the prompt in main.go or try different models
