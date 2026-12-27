vim.opt.updatetime = 200

require('mason').setup({
  ui = {
    icons = {
      package_installed = '[+]',
      package_pending = '[%]',
      package_uninstalled = '[x]',
    },
  },
})
vim.lsp.config('texlab', {
  capabilities = require('blink.cmp').get_lsp_capabilities(),
})

require('mason-lspconfig').setup({
  ensure_installed = { 'lua_ls', 'ts_ls', 'basedpyright', 'texlab' },
  automatic_enable = true,
})

require('blink.cmp').setup({
  keymap = {
    preset = 'default',
    ['<CR>'] = { 'select_and_accept', 'fallback' },
  },
  appearance = {
    nerd_font_variant = 'mono'
  },
  completion = {
    documentation = { auto_show = true }
  },
  sources = {
    default = { 'lsp', 'path', 'snippets', 'buffer' },
  },
  fuzzy = {
    implementation = 'prefer_rust_with_warning'
  }
})

require('conform').setup({
  formatters_by_ft = {
    javascript = { 'prettierd' },
    typescript = { 'prettierd' },
    html = { 'prettierd' },
    css = { 'prettierd' },
    typescriptreact = { 'prettierd' },
    javascriptreact = { 'prettierd' },
    markdown = { 'prettierd' },
    json = { 'prettierd' },
    yaml = { 'prettierd' },
    python = { 'black' },
  },
})

vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      diagnostics = { globals = { 'vim' } },
      workspace = {
        checkThirdParty = false,
        library = {
          vim.env.VIMRUNTIME,
        },
      },
    },
  },
})

vim.keymap.set('n', '<leader>td', function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
  vim.notify('Diagnostics ' .. (vim.diagnostic.is_enabled() and 'enabled' or 'disabled'))
end, { desc = 'Toggle diagnostics' })

vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(ev)
    local map = function(keys, func, desc)
      vim.keymap.set('n', keys, func, { buffer = ev.buf, desc = 'LSP: ' .. desc })
    end

    map('gd', vim.lsp.buf.definition, 'Go to Definition')
    map('gD', vim.lsp.buf.declaration, 'Go to Declaration')
    map('gr', vim.lsp.buf.references, 'Go to References')
    map('gi', vim.lsp.buf.implementation, 'Go to Implementation')
    map('K', vim.lsp.buf.hover, 'Hover Docs')
    map('<leader>rn', vim.lsp.buf.rename, 'Rename')
    map('<leader>ca', vim.lsp.buf.code_action, 'Code Action')
    map('[d', function() vim.diagnostic.jump({ count = -1, float = true }) end, 'Prev Diagnostic')
    map(']d', function() vim.diagnostic.jump({ count = 1, float = true }) end, 'Next Diagnostic')
  end,
})

vim.api.nvim_create_autocmd('CursorHold', {
  desc = 'Highlight symbol under cursor on CursorHold',
  callback = function()
    if vim.diagnostic.is_enabled() then
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_get_config(win).relative ~= "" then
          return
        end
      end

      vim.diagnostic.open_float(nil, { focus = false })
    end
  end,
})

local autoformat = true

vim.keymap.set('n', '<leader>tf', function()
  autoformat = not autoformat
  vim.notify('Autoformat ' .. (autoformat and 'enabled' or 'disabled'))
end, { desc = 'Toggle autoformat' })

vim.api.nvim_create_autocmd('BufWritePre', {
  desc = 'Automatically format buffer when Write',
  callback = function()
    if autoformat then
      require('conform').format({ async = false, lsp_fallback = true })
    end
  end,
})

vim.keymap.set("n", "<C-d>", function()
  if vim.fn.pumvisible() == 1 then
    return "<C-d>"
  end

  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_config(win).relative ~= "" then
      vim.api.nvim_win_call(win, function()
        vim.cmd("normal! \6") -- <C-f>
      end)
      return
    end
  end
  return "<C-d>"
end, { desc = "Scroll float down" })

vim.keymap.set("n", "<C-u>", function()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_config(win).relative ~= "" then
      vim.api.nvim_win_call(win, function()
        vim.cmd("normal! \2") -- <C-b>
      end)
      return
    end
  end
  return "<C-u>"
end, { desc = "Scroll float up" })
