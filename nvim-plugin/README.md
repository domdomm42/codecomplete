# CodeComplete - AI-Powered Neovim Autocomplete

A Neovim plugin that provides AI-powered code completion similar to Cursor Tab, using your custom backend.

## Features

- Automatic completion trigger on typing pause (300ms default)
- Inline ghost text suggestions
- Ctrl+J to accept completions
- Configurable backend URL and settings
- Works with all major plugin managers

## Prerequisites

- Neovim 0.8+ (0.10+ recommended for better performance)
- `curl` command-line tool
- Running backend server at `http://localhost:8000/complete`

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  dir = "/home/oudom/personal-projects/codecomplete/nvim-plugin",
  config = function()
    require('codecomplete').setup({
      backend_url = "http://localhost:8000/complete",
      debounce_ms = 300,
      accept_key = "<C-j>",
      enabled = true,
      debug = false,
    })
  end
}
```

### Using [packer.nvim](https://github.com/wq/packer.nvim)

```lua
use {
  '/home/oudom/personal-projects/codecomplete/nvim-plugin',
  config = function()
    require('codecomplete').setup()
  end
}
```

### Using [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug '/home/oudom/personal-projects/codecomplete/nvim-plugin'

lua << EOF
require('codecomplete').setup()
EOF
```

### Manual Installation

Copy the `nvim-plugin` directory to your Neovim config:

```bash
cp -r nvim-plugin ~/.config/nvim/pack/plugins/start/codecomplete
```

## Configuration

Default configuration:

```lua
require('codecomplete').setup({
  backend_url = "http://localhost:8000/complete",  -- Backend API endpoint
  debounce_ms = 300,                               -- Delay before requesting completion
  accept_key = "<C-j>",                            -- Key to accept suggestion
  enabled = true,                                  -- Enable on startup
  debug = false,                                   -- Print debug messages
})
```

## Usage

1. Start your backend server:
   ```bash
   cd /home/oudom/personal-projects/codecomplete
   go run main.go
   ```

2. Open Neovim and start typing in insert mode

3. After a brief pause (300ms), you'll see ghost text suggestions appear

4. Press `Ctrl+J` to accept the suggestion

## Commands

- `:CodeCompleteEnable` - Enable completions
- `:CodeCompleteDisable` - Disable completions
- `:CodeCompleteToggle` - Toggle completions on/off

## Keybindings

- `<C-j>` (Insert mode) - Accept current suggestion (configurable)

## How It Works

1. When you pause typing in insert mode, the plugin captures:
   - Current file content
   - Cursor position
   - File type/language
   - Filename

2. This context is sent to your backend at `http://localhost:8000/complete`

3. The backend uses Groq's API to generate a completion

4. The completion appears as inline ghost text at your cursor

5. Press Ctrl+J to accept and insert the suggestion

## Troubleshooting

### No suggestions appearing

1. Check that your backend is running:
   ```bash
   curl http://localhost:8000/complete
   ```

2. Enable debug mode to see error messages:
   ```lua
   require('codecomplete').setup({ debug = true })
   ```

3. Check that curl is installed:
   ```bash
   which curl
   ```

### Suggestions are slow

- Reduce the debounce delay:
  ```lua
  require('codecomplete').setup({ debounce_ms = 150 })
  ```

### Keybinding conflicts

- Change the accept key:
  ```lua
  require('codecomplete').setup({ accept_key = "<C-y>" })
  ```

## Backend API

The plugin expects the backend to accept POST requests with this JSON structure:

```json
{
  "Filename": "main.go",
  "Language": "go",
  "FileContent": "package main...",
  "CursorPosition": 42
}
```

And return a string response with the completion text.

## License

MIT
