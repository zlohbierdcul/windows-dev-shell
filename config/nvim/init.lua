-- windows-dev-shell: minimal Neovim starter config.
--
-- Deliberately small: sensible options plus the Windows/MSYS2 specifics.
-- For a full IDE setup, put your own config here or install with
--   .\install.ps1 -NvimConfigRepo <git-url>
-- (e.g. a fork of kickstart.nvim). See docs/04-neovim.md.

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.mouse = 'a'
opt.clipboard = 'unnamedplus' -- Windows clipboard (win32yank ships with Neovim for Windows)
opt.ignorecase = true
opt.smartcase = true
opt.undofile = true
opt.signcolumn = 'yes'
opt.splitright = true
opt.splitbelow = true
opt.termguicolors = true
opt.expandtab = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.scrolloff = 8
opt.updatetime = 250
opt.fileformats = { 'unix', 'dos' } -- prefer LF for new files, keep CRLF files as they are

-- ripgrep for :grep
if vim.fn.executable('rg') == 1 then
  opt.grepprg = 'rg --vimgrep --smart-case'
  opt.grepformat = '%f:%l:%c:%m'
end

-- Use MSYS2 bash for :!, :terminal and system() when Neovim was started from the
-- MSYS2 shell. Guarded so C:\Windows\System32\bash.exe (the WSL launcher) is never used.
if vim.fn.has('win32') == 1 and vim.env.MSYSTEM then
  local bash = vim.fn.exepath('bash')
  if bash ~= '' and not bash:lower():find('system32', 1, true) then
    opt.shell = '"' .. bash .. '"' -- quoted: the path may contain spaces
    opt.shellcmdflag = '-c'
    opt.shellquote = ''
    opt.shellxquote = ''
    -- Temp file names are Windows paths with backslashes: quote them for bash.
    opt.shellredir = '>"%s" 2>&1'
    opt.shellpipe = '2>&1 | tee "%s"'
    -- Filters (:%!cmd) use pipes instead of temp files (unquoted input redirect).
    opt.shelltemp = false
  end
end

-- A few keymaps
local map = vim.keymap.set
map('n', '<Esc>', '<cmd>nohlsearch<CR>')
map('n', '<leader>e', vim.diagnostic.open_float, { desc = 'Show diagnostic' })
map('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Diagnostics to location list' })
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Leave terminal mode' })
map('n', '<C-h>', '<C-w>h')
map('n', '<C-j>', '<C-w>j')
map('n', '<C-k>', '<C-w>k')
map('n', '<C-l>', '<C-w>l')

-- Highlight yanked text
vim.api.nvim_create_autocmd('TextYankPost', {
  group = vim.api.nvim_create_augroup('devshell-yank', { clear = true }),
  callback = function() vim.hl.on_yank() end,
})
