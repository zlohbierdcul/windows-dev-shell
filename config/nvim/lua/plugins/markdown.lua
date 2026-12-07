-- ============================================================================
-- MARKDOWN
--   Im Editor formatiert anzeigen (render-markdown): Überschriften, Tabellen,
--   Checkboxen, Codeblöcke. In der Cursorzeile steht der Rohtext zum Bearbeiten.
--     <leader>um  Darstellung ein/aus
--   Live-Vorschau im Browser (markdown-preview), auch mit Bildern und Mermaid:
--     <leader>mp  Vorschau ein/aus
-- ============================================================================
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    keys = {
      { "<leader>um", "<cmd>RenderMarkdown toggle<cr>", desc = "Markdown-Darstellung an/aus", ft = "markdown" },
    },
    opts = {
      file_types = { "markdown" },
      heading = { sign = false },
      code = { sign = false, width = "block", right_pad = 2 },
      latex = { enabled = false }, -- Formeln zeigt die Browser-Vorschau
    },
  },

  {
    "iamcco/markdown-preview.nvim",
    ft = { "markdown" },
    cmd = { "MarkdownPreview", "MarkdownPreviewStop", "MarkdownPreviewToggle" },
    build = "cd app && npm install",
    init = function()
      vim.g.mkdp_auto_close = 1 -- Vorschau schließt sich, wenn du die Datei verlässt
      vim.g.mkdp_theme = "dark"
    end,
    keys = {
      { "<leader>mp", "<cmd>MarkdownPreviewToggle<cr>", desc = "Markdown-Vorschau im Browser", ft = "markdown" },
    },
  },
}
