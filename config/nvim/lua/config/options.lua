local opt = vim.opt

-- Darstellung
opt.number = true
opt.relativenumber = true -- relative Zeilennummern (mit <leader>ur umschaltbar)
opt.cursorline = true
opt.signcolumn = "yes"
opt.termguicolors = true
opt.showmode = false -- Modus steht in der Statusleiste
opt.wrap = false
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.laststatus = 3 -- eine globale Statusleiste
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
opt.fillchars = { eob = " " }
opt.pumheight = 12

-- Bedienung wie in einem "normalen" Editor
opt.mouse = "a"
opt.confirm = true -- beim Schließen ungespeicherter Dateien nachfragen statt Fehler
opt.undofile = true -- Undo-Historie bleibt nach Neustart erhalten
opt.swapfile = false
opt.updatetime = 250
opt.timeoutlen = 400
opt.splitright = true
opt.splitbelow = true

-- System-Zwischenablage (Ctrl+C/Ctrl+V in anderen Programmen)
vim.schedule(function()
  opt.clipboard = "unnamedplus"
end)

-- Suche
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split" -- Live-Vorschau bei :%s/…/…/

-- Einrückung (wird pro Datei von editorconfig / LSP überschrieben)
opt.expandtab = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.smartindent = true

-- Folding über Treesitter, standardmäßig alles offen
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldlevel = 99
opt.foldlevelstart = 99

-- Netrw aus (Dateibaum übernimmt Neo-tree)
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Format-on-save standardmäßig AUS (verhindert riesige Diffs in fremden Repos).
-- Umschalten mit <leader>uf
vim.g.autoformat = false

-- Aus der Git Bash gestartet steht $SHELL auf "/usr/bin/bash". Diesen Pfad kann Windows nicht
-- starten, dann brechen Terminal, :!-Befehle und Plugins ab. In dem Fall cmd.exe verwenden.
if vim.fn.has("win32") == 1 and vim.fn.executable(vim.o.shell) == 0 then
  vim.o.shell = "cmd.exe"
  vim.o.shellcmdflag = "/s /c"
  vim.o.shellquote = ""
  vim.o.shellxquote = '"'
  vim.o.shellpipe = ">%s 2>&1"
  vim.o.shellredir = ">%s 2>&1"
end

-- Shell für das integrierte Terminal (Ctrl+\):
-- aus der Git Bash gestartet -> Git Bash, sonst PowerShell
local git_bash = "C:/Program Files/Git/bin/bash.exe"
if vim.env.MSYSTEM and vim.fn.executable(git_bash) == 1 then
  vim.g.term_shell = { git_bash, "--login", "-i" }
else
  vim.g.term_shell = { vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell", "-NoLogo" }
end
