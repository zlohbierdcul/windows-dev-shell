-- Allgemeine Tastenkürzel. Plugin-spezifische stehen in lua/plugins/*.lua
-- <leader> = Leertaste. Drück <leader> und warte: which-key zeigt alle Optionen.
local map = vim.keymap.set

-- VSCode-artige Basics -------------------------------------------------------
map({ "n", "i", "v" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Speichern" })
map("n", "<C-a>", "ggVG", { desc = "Alles markieren" })
map("n", "<C-z>", "u", { desc = "Rückgängig" })
map("i", "<C-z>", "<C-o>u", { desc = "Rückgängig" })

-- Kommentieren mit Ctrl+/ (Terminal sendet dafür oft <C-_>)
map("n", "<C-/>", "gcc", { remap = true, desc = "Zeile kommentieren" })
map("v", "<C-/>", "gc", { remap = true, desc = "Auswahl kommentieren" })
map("n", "<C-_>", "gcc", { remap = true, desc = "Zeile kommentieren" })
map("v", "<C-_>", "gc", { remap = true, desc = "Auswahl kommentieren" })

-- Zeilen verschieben mit Alt+Hoch/Runter (wie VSCode)
map("n", "<A-Down>", "<cmd>m .+1<cr>==", { desc = "Zeile runter" })
map("n", "<A-Up>", "<cmd>m .-2<cr>==", { desc = "Zeile hoch" })
map("i", "<A-Down>", "<esc><cmd>m .+1<cr>==gi", { desc = "Zeile runter" })
map("i", "<A-Up>", "<esc><cmd>m .-2<cr>==gi", { desc = "Zeile hoch" })
map("v", "<A-Down>", ":m '>+1<cr>gv=gv", { desc = "Auswahl runter", silent = true })
map("v", "<A-Up>", ":m '<-2<cr>gv=gv", { desc = "Auswahl hoch", silent = true })

-- Einrücken im Visual-Mode, Auswahl bleibt erhalten
map("v", "<", "<gv")
map("v", ">", ">gv")
map("v", "<Tab>", ">gv")
map("v", "<S-Tab>", "<gv")

-- Suchmarkierung mit Esc löschen
map("n", "<esc>", "<cmd>nohlsearch<cr><esc>")

-- Fenster ------------------------------------------------------------------
map("n", "<C-h>", "<C-w>h", { desc = "Fenster links" })
map("n", "<C-j>", "<C-w>j", { desc = "Fenster unten" })
map("n", "<C-k>", "<C-w>k", { desc = "Fenster oben" })
map("n", "<C-l>", "<C-w>l", { desc = "Fenster rechts" })
map("n", "<leader>w|", "<cmd>vsplit<cr>", { desc = "Vertikal teilen" })
map("n", "<leader>w-", "<cmd>split<cr>", { desc = "Horizontal teilen" })
map("n", "<leader>wd", "<cmd>close<cr>", { desc = "Fenster schließen" })
map("n", "<C-Up>", "<cmd>resize +2<cr>")
map("n", "<C-Down>", "<cmd>resize -2<cr>")
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>")
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>")

-- Tabs/Buffer (Bufferline oben) --------------------------------------------
map("n", "<S-h>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Vorheriger Tab" })
map("n", "<S-l>", "<cmd>BufferLineCycleNext<cr>", { desc = "Nächster Tab" })
map("n", "<C-PageUp>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Vorheriger Tab" })
map("n", "<C-PageDown>", "<cmd>BufferLineCycleNext<cr>", { desc = "Nächster Tab" })

-- Diagnosen (Fehler/Warnungen) -----------------------------------------------
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Fehler der Zeile anzeigen" })
map("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = "Nächster Fehler" })
map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, { desc = "Vorheriger Fehler" })
map("n", "<F8>", function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = "Nächster Fehler" })

-- Umschalter -----------------------------------------------------------------
map("n", "<leader>uw", function() vim.wo.wrap = not vim.wo.wrap end, { desc = "Zeilenumbruch an/aus" })
map("n", "<leader>ur", function() vim.wo.relativenumber = not vim.wo.relativenumber end,
  { desc = "Relative Zeilennummern an/aus" })
map("n", "<leader>uf", function()
  vim.g.autoformat = not vim.g.autoformat
  vim.notify("Format beim Speichern: " .. (vim.g.autoformat and "AN" or "AUS"))
end, { desc = "Format beim Speichern an/aus" })
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = "Inlay Hints an/aus" })

-- Sonstiges ------------------------------------------------------------------
map("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Neovim beenden" })
map("n", "<leader>l", "<cmd>Lazy<cr>", { desc = "Plugins (Lazy)" })
map("n", "<leader>cm", "<cmd>Mason<cr>", { desc = "Language Server (Mason)" })

-- Terminal: zweimal Esc verlässt den Eingabemodus im Terminal
map("t", "<esc><esc>", "<C-\\><C-n>", { desc = "Terminal: Normal-Mode" })

-- Zurück / Vorwärts springen (z. B. nach gd / F12) ---------------------------
-- Ctrl+O = zurück, Ctrl+I bzw. Tab = vorwärts (Vim-Standard); dazu wie in VSCode:
map("n", "<A-Left>", "<C-o>", { desc = "Zurück (vorherige Position)" })
map("n", "<A-Right>", "<C-i>", { desc = "Vorwärts" })
map("n", "<X1Mouse>", "<C-o>", { desc = "Zurück (Maustaste)" })
map("n", "<X2Mouse>", "<C-i>", { desc = "Vorwärts (Maustaste)" })
