" codecomplete.vim - AI-powered code completion for Neovim
" Maintainer: Your Name

if exists('g:loaded_codecomplete')
  finish
endif
let g:loaded_codecomplete = 1

" Initialize the plugin with default settings
lua << EOF
require('codecomplete').setup()
EOF
