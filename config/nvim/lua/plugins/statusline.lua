require('lualine').setup({
  options = {
    section_separators = '',
    component_separators = '',
    globalstatus = true,
  },
  sections = {
    lualine_a = { 'mode' },
    lualine_b = {
      {
        'branch',
        icon = 'λ',
      },
    },
    lualine_c = { { 'filename', path = 1 }, 'diagnostics', },
    lualine_x = { 'filetype' },
    lualine_y = { 'progress', },
    lualine_z = {
      {
        function()
          local ft = vim.bo.filetype

          if ft == "markdown" or ft == "text" then
            local words = vim.fn.wordcount().words or 0
            return tostring(words) .. " words"
          end

          return ""
        end,
        padding = { left = 1, right = 0 }
      },
      'location',
      {
        -- https://github.com/nvim-lualine/lualine.nvim/wiki/Component-snippets#trailing-whitespaces
        function()
          local space = vim.fn.search([[\s\+$]], 'nwc')
          return space ~= 0 and "TW:" .. space or ""
        end,
        color = 'TSWarning',
      },
      -- https://github.com/nvim-lualine/lualine.nvim/wiki/Component-snippets#trailing-whitespaces
      {
        function()
          local space_pat = [[\v^ +]]
          local tab_pat = [[\v^\t+]]
          local space_indent = vim.fn.search(space_pat, 'nwc')
          local tab_indent = vim.fn.search(tab_pat, 'nwc')
          local mixed = (space_indent > 0 and tab_indent > 0)
          local mixed_same_line
          if not mixed then
            mixed_same_line = vim.fn.search([[\v^(\t+ | +\t)]], 'nwc')
            mixed = mixed_same_line > 0
          end
          if not mixed then return '' end
          if mixed_same_line ~= nil and mixed_same_line > 0 then
            return 'MI:' .. mixed_same_line
          end
          local space_indent_cnt = vim.fn.searchcount({ pattern = space_pat, max_count = 1e3 }).total
          local tab_indent_cnt = vim.fn.searchcount({ pattern = tab_pat, max_count = 1e3 }).total
          if space_indent_cnt > tab_indent_cnt then
            return 'MI:' .. tab_indent
          else
            return 'MI:' .. space_indent
          end
        end,
        color = 'TSWarning',
      },
    },
  },
  tabline = {
    lualine_a = { { 'buffers', show_filename_only = false } },
    lualine_b = { 'searchcount' },
    lualine_c = {},
    lualine_x = {},
    lualine_y = {},
    lualine_z = { { 'tabs', } }
  },
})
