local keymap = vim.keymap

--- Remap Keys ---
-- Use backtick as prefix key for tmux
keymap.set({ 'i' }, '<C-b>', '`', { noremap = true })

-- Command mode
keymap.set('c', '<C-a>', '<C-b>', { noremap = true })
keymap.set('c', '<C-j>', '<Down>', { noremap = true })
keymap.set('c', '<C-k>', '<Up>', { noremap = true })

-- Normal, Visual, and Operator-Pending modes
-- Clipboard copy paste
keymap.set({ 'n', 'v', 'o' }, 'gy', '"+y', { noremap = true })
keymap.set({ 'n', 'v', 'o' }, 'gp', '"+p', { noremap = true })
keymap.set({ 'n', 'v', 'o' }, 'gP', '"+P', { noremap = true })

local charsearch_opts = { silent = true, noremap = true, expr = true }
keymap.set({ 'n', 'v', 'o' }, ';', [[getcharsearch().forward ? ';' : ',']], charsearch_opts)
keymap.set({ 'n', 'v', 'o' }, ',', [[getcharsearch().forward ? ',' : ';']], charsearch_opts)

-- Normal mode
keymap.set('n', '<F1>', ':Helptags<CR>', { noremap = true, silent = true })

-- tab is ctrl-i, map shift tab to ctrl-o
keymap.set('n', '<S-Tab>', '<C-o>', { noremap = true, silent = true })

-- Keep cursor at the start of line when joining lines (use ex version to fail J silently when there's no lines to join)
keymap.set('n', 'J', 'mz:silent! normal! J<CR>`z:delm z<CR>', { silent = true })

keymap.set('n', 'gJ', ':TSJJoin<CR>', { silent = true })
keymap.set('n', 'gS', ':TSJSplit<CR>', { silent = true })

-- quickly delete marks: https://vi.stackexchange.com/a/13992
keymap.set('n', 'dm', ":execute 'delmarks '.nr2char(getchar())<CR>", { silent = true })

keymap.set('n', '[g', '<Plug>(GitGutterPrevHunk)', { silent = true, noremap = true })
keymap.set('n', ']g', '<Plug>(GitGutterNextHunk)', { silent = true, noremap = true })

-- Don't add { and } movements to the jumplist
-- https://superuser.com/questions/836784/in-vim-dont-store-motions-in-jumplist
local para_opts = { noremap = true, silent = true }
keymap.set('n', '{', [[:execute "keepjumps norm! " . v:count1 . "{"<CR>]], para_opts)
keymap.set('n', '}', [[:execute "keepjumps norm! " . v:count1 . "}"<CR>]], para_opts)

-- Add <count>j and <count>k to the jumplist
-- https://stackoverflow.com/questions/29746445/is-there-a-vim-command-to-undo-the-last-motion-e-g-countj-or-ctrl-f/29746735#29746735
local jk_opts = { noremap = true, silent = true, expr = true }
keymap.set('n', 'j', [[(v:count > 1 ? "m'" . v:count : '') . 'j']], jk_opts)
keymap.set('n', 'k', [[(v:count > 1 ? "m'" . v:count : '') . 'k']], jk_opts)

-- always keep cursor in middle when moving between matches
keymap.set('n', 'n', 'nzzzv', { noremap = true, silent = true })
keymap.set('n', 'N', 'Nzzzv', { noremap = true, silent = true })

-- Replace word under cursor
keymap.set('n', '<C-s>', [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gIc<Left><Left><Left><Left>]])
keymap.set('v', '<C-s>', [["0y:%s/<C-r>=escape(@0, '/\')<CR>/<C-r>=escape(@0, '/\')<CR>/gIc<Left><Left><Left><Left>]])

-- keep selection after indenting
keymap.set('v', '>', '>gv', { noremap = true })
keymap.set('v', '<', '<gv', { noremap = true })

-- fzf mappings
keymap.set('n', '<C-p>', ':Files<CR>', { silent = true })
keymap.set('n', '<Leader>f', ':BLines<CR>', { silent = true })
keymap.set('v', '<Leader>f', '"0y:BLines <C-r>0<CR>', { silent = true })
keymap.set('n', '<Leader>F', ':Grep<CR>', { silent = true })
keymap.set('v', '<Leader>F', '"0y:Grep <C-r>0<CR>', { silent = true })

-- Integration with Tmux navigation
keymap.set('n', '<C-w>h', ':TmuxNavigateLeft<CR>', { silent = true })
keymap.set('n', '<C-w>j', ':TmuxNavigateDown<CR>', { silent = true })
keymap.set('n', '<C-w>k', ':TmuxNavigateUp<CR>', { silent = true })
keymap.set('n', '<C-w>l', ':TmuxNavigateRight<CR>', { silent = true })
keymap.set('n', '<C-w>p', ':TmuxNavigatePrevious<CR>', { silent = true })

keymap.set('n', '<Leader>bb', ':Buffers<CR>', { silent = true, noremap = true })
keymap.set('n', '<Leader>bd', ':Bdelete<CR>', { silent = true, noremap = true })
keymap.set('n', '<Leader>by', ':%y+<CR>', { silent = true, noremap = true })

keymap.set('n', '<Leader>mm', ':BMarks<CR>', { silent = true, noremap = true })
keymap.set('n', '<Leader>mf', ':Marks ABCDEFGHIJKLMNOPQRSTUVWXYZ<CR>', { silent = true, noremap = true })

keymap.set('n', '<Leader>T', ':NvimTreeFindFile<CR>', { silent = true, noremap = true })
keymap.set('n', '<Leader>Q', ':bufdo bwipeout<CR>', { silent = true, noremap = true })

keymap.set('n', '<Leader>d<Space>', ':%s/\\s\\+$//ge<CR>:noh<CR>', { silent = true, noremap = true })

-- Git stuffs
keymap.set('n', '<Leader>gg', ':tab Git<CR>', { silent = true, noremap = true })
keymap.set('n', '<Leader>gb', ':Git blame<CR>', { silent = true, noremap = true })
keymap.set('n', '<Leader>gl', ':Commits<CR>', { silent = true, noremap = true })
keymap.set({ 'n', 'v', }, '<Leader>gs', ':GitGutterStageHunk<CR>', { silent = true, noremap = true })
keymap.set({ 'n', 'v', }, '<Leader>gu', ':GitGutterUndoHunk<CR>', { silent = true, noremap = true })
keymap.set({ 'n', 'v', }, '<Leader>gp', ':GitGutterPreviewHunk<CR>', { silent = true, noremap = true })

keymap.set('n', '<leader>zz', function()
  local win_amount = #vim.api.nvim_tabpage_list_wins(0)

  if win_amount > 1 then
    vim.cmd('$tab split')
  else
    -- keep position
    vim.cmd.normal("mZ")
    vim.cmd('silent! tabclose')
    vim.cmd.normal("`Z")
    vim.cmd('delmarks Z')
  end
end, { silent = true, noremap = true })

vim.keymap.set("n", "<leader>qf", function()
  local qf_open = vim.fn.getqflist({ winid = 0 }).winid ~= 0

  if qf_open then
    vim.cmd("cclose")
  else
    if vim.tbl_isempty(vim.fn.getqflist()) then
      vim.notify("Quickfix list is empty", vim.log.levels.INFO)
    else
      vim.cmd("copen")
    end
  end
end, { desc = "Toggle quickfix list" })
