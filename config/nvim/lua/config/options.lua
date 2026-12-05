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

-- Shell für :!-Befehle, system() und das integrierte Terminal (Ctrl+\):
-- Aus MSYS2 oder der Git Bash gestartet ($MSYSTEM gesetzt) -> genau diese bash
-- (MSYS2: C:\msys64\usr\bin\bash.exe, Git Bash: C:\Program Files\Git\usr\bin\bash.exe).
-- System32\bash.exe ist der WSL-Starter und wird nie genommen.
local function msys_bash()
  if vim.fn.has("win32") == 0 or not vim.env.MSYSTEM then return nil end
  local bash = vim.fn.exepath("bash")
  if bash == "" or bash:lower():find("system32", 1, true) then return nil end
  return bash
end

local bash = msys_bash()
if bash then
  vim.o.shell = '"' .. bash .. '"'   -- in Anführungszeichen: Pfad kann Leerzeichen enthalten
  vim.o.shellcmdflag = "-c"
  vim.o.shellquote = ""
  vim.o.shellxquote = ""
  vim.o.shellredir = '>"%s" 2>&1'    -- Temp-Dateien sind Windows-Pfade mit Backslashes
  vim.o.shellpipe = '2>&1 | tee "%s"'
  vim.o.shelltemp = false            -- Filter (:%!cmd) über Pipes statt Temp-Dateien
  vim.g.term_shell = { bash, "--login", "-i" }
else
  -- $SHELL kann auf "/usr/bin/bash" stehen, den Windows nicht starten kann. Dann brechen
  -- Terminal, :!-Befehle und Plugins ab, deshalb in dem Fall cmd.exe verwenden.
  if vim.fn.has("win32") == 1 and vim.fn.executable(vim.o.shell) == 0 then
    vim.o.shell = "cmd.exe"
    vim.o.shellcmdflag = "/s /c"
    vim.o.shellquote = ""
    vim.o.shellxquote = '"'
    vim.o.shellpipe = ">%s 2>&1"
    vim.o.shellredir = ">%s 2>&1"
  end
  vim.g.term_shell = { vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell", "-NoLogo" }
end
