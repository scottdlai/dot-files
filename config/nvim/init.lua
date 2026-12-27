local Plug = vim.fn['plug#']

local fzf_install = vim.fn['fzf#install']

vim.call('plug#begin')
-- lsp
Plug('saghen/blink.cmp', { tag = 'v1.*' })
Plug('neovim/nvim-lspconfig')
Plug('mason-org/mason.nvim')
Plug('mason-org/mason-lspconfig.nvim')
Plug('stevearc/conform.nvim')

Plug('nvim-tree/nvim-tree.lua')

-- fzf
Plug('junegunn/fzf', { ['do'] = function() fzf_install() end })
Plug('junegunn/fzf.vim')

-- syntax stuffs
Plug('nvim-treesitter/nvim-treesitter', { ['do'] = ':TSUpdate', ['branch'] = 'main' })
Plug('nvim-treesitter/nvim-treesitter-textobjects')
Plug('lervag/vimtex', { tag = 'v2.18' })

-- utilities
Plug('tpope/vim-fugitive')
Plug('airblade/vim-gitgutter')
Plug('echasnovski/mini.surround')
-- quit buffer without removing splits
Plug('scottdlai/vim-bbye')
Plug('christoomey/vim-tmux-navigator')

Plug('unblevable/quick-scope')
Plug('Wansmer/treesj')

Plug('catgoose/nvim-colorizer.lua')

Plug('windwp/nvim-autopairs')

Plug('chentoast/marks.nvim')

-- themes
-- this one supports treesitter
Plug('sainnhe/gruvbox-material')

-- status bar
Plug('nvim-lualine/lualine.nvim')
vim.call('plug#end')

-- set leader key before loading plugins
vim.g.mapleader = ' '
vim.g.maplocalleader = '<Bslash>'

-- plugins
require('plugins')

-- personal settings
require('scottdlai')
