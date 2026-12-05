-- ============================================================================
-- COLORTHEMES
-- Auswählen mit <leader>ft (Live-Vorschau). Die Auswahl wird gespeichert.
--
-- Neues Theme installieren: einfach einen weiteren Eintrag unten hinzufügen,
-- z. B.   { "folke/tokyonight.nvim", lazy = false, priority = 1000 },
-- Neovim neu starten -> lazy.nvim installiert es automatisch.
-- Themes finden: https://dotfyle.com/neovim/colorscheme/top
-- ============================================================================
return {
  { "folke/tokyonight.nvim", lazy = false, priority = 1000, opts = { style = "night" } },
  { "catppuccin/nvim", name = "catppuccin", lazy = false, priority = 1000 },
  { "rebelot/kanagawa.nvim", lazy = false, priority = 1000 },
  { "rose-pine/neovim", name = "rose-pine", lazy = false, priority = 1000 },
  { "ellisonleao/gruvbox.nvim", lazy = false, priority = 1000 },
  { "navarasu/onedark.nvim", lazy = false, priority = 1000 },
  { "Mofiqul/vscode.nvim", lazy = false, priority = 1000 }, -- VSCode Dark+/Light+
  { "EdenEast/nightfox.nvim", lazy = false, priority = 1000 },
  { "projekt0n/github-nvim-theme", name = "github-theme", lazy = false, priority = 1000 },
}
