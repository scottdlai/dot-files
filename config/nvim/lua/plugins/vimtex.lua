-- VimTeX handles LaTeX highlighting, project builds, and SyncTeX.
vim.g.vimtex_compiler_method = 'latexmk'

if vim.fn.has('mac') == 1 then
  -- GUI sessions may not inherit the PATH set by the TeX Live installer.
  local texbin = '/Library/TeX/texbin'
  local path = vim.split(vim.env.PATH or '', ':', { trimempty = true })
  if vim.fn.isdirectory(texbin) == 1 and not vim.list_contains(path, texbin) then
    table.insert(path, texbin)
    vim.env.PATH = table.concat(path, ':')
  end

  vim.g.vimtex_view_method = 'skim'
end
