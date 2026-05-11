-- configuration
require('nvim-treesitter-textobjects').setup {
  select = {
    -- Automatically jump forward to textobj, similar to targets.vim
    lookahead = true,
  },
  move = {
    -- whether to set jumps in the jumplist
    set_jumps = true,
  },
}

-- keymaps
-- You can use the capture groups defined in `textobjects.scm`
vim.keymap.set({ 'x', 'o' }, 'af', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@function.outer', 'textobjects')
end)

vim.keymap.set({ 'x', 'o' }, 'if', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@function.inner', 'textobjects')
end)

vim.keymap.set({ 'x', 'o' }, 'aa', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@parameter.outer', 'textobjects')
end)

vim.keymap.set({ 'x', 'o' }, 'ia', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@parameter.inner', 'textobjects')
end)

vim.keymap.set({ 'x', 'o' }, 'ac', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@class.outer', 'textobjects')
end)

vim.keymap.set({ 'x', 'o' }, 'ic', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@class.inner', 'textobjects')
end)

-- You can also use captures from other query groups like `locals.scm`
vim.keymap.set({ 'x', 'o' }, 'as', function()
  require 'nvim-treesitter-textobjects.select'.select_textobject('@local.scope', 'locals')
end)

vim.keymap.set({ 'n', 'x', 'o' }, ']f', function()
  require('nvim-treesitter-textobjects.move').goto_next_start('@function.outer', 'textobjects')
end)
vim.keymap.set({ 'n', 'x', 'o' }, ']c', function()
  require('nvim-treesitter-textobjects.move').goto_next_start('@class.outer', 'textobjects')
end)
vim.keymap.set({ 'n', 'x', 'o' }, ']s', function()
  require('nvim-treesitter-textobjects.move').goto_next_start('@local.scope', 'locals')
end)
vim.keymap.set({ 'n', 'x', 'o' }, '[f', function()
  require('nvim-treesitter-textobjects.move').goto_previous_start('@function.outer', 'textobjects')
end)
vim.keymap.set({ 'n', 'x', 'o' }, '[c', function()
  require('nvim-treesitter-textobjects.move').goto_previous_start('@class.outer', 'textobjects')
end)
vim.keymap.set({ 'n', 'x', 'o' }, '[s', function()
  require('nvim-treesitter-textobjects.move').goto_previous_start('@local.scope', 'locals')
end)

vim.keymap.set('n', '<Leader>sa', function()
  require('nvim-treesitter-textobjects.swap').swap_next '@parameter.inner'
end)
vim.keymap.set('n', '<Leader>sA', function()
  require('nvim-treesitter-textobjects.swap').swap_previous '@parameter.inner'
end)
