-- Editor-Komfort: Git, Formatierung, Problems-Panel, Klammern
return {
  -- Git-Markierungen am Rand + Blame
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      current_line_blame = false, -- mit <leader>hB umschaltbar (wie GitLens)
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(l, r, desc, mode)
          vim.keymap.set(mode or "n", l, r, { buffer = buf, desc = desc })
        end
        map("]h", function() gs.nav_hunk("next") end, "Nächste Änderung")
        map("[h", function() gs.nav_hunk("prev") end, "Vorherige Änderung")
        map("<leader>hp", gs.preview_hunk, "Änderung anzeigen")
        map("<leader>hs", gs.stage_hunk, "Änderung stagen", { "n", "v" })
        map("<leader>hr", gs.reset_hunk, "Änderung verwerfen", { "n", "v" })
        map("<leader>hb", function() gs.blame_line({ full = true }) end, "Blame Zeile")
        map("<leader>hB", gs.toggle_current_line_blame, "Inline-Blame an/aus")
        map("<leader>hd", gs.diffthis, "Diff zu Index")
      end,
    },
  },

  -- Formatierung (Prettier, Stylua, sonst LSP)
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    keys = {
      {
        "<leader>cf",
        function() require("conform").format({ async = true, lsp_format = "fallback" }) end,
        mode = { "n", "v" },
        desc = "Formatieren",
      },
      {
        "<S-A-f>",
        function() require("conform").format({ async = true, lsp_format = "fallback" }) end,
        mode = { "n", "v" },
        desc = "Formatieren",
      },
    },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        javascript = { "prettier" },
        typescript = { "prettier" },
        javascriptreact = { "prettier" },
        typescriptreact = { "prettier" },
        html = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        json = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },
      },
      format_on_save = function()
        if not vim.g.autoformat then return end
        return { timeout_ms = 1500, lsp_format = "fallback" }
      end,
    },
  },

  -- "Problems"-Panel wie in VSCode
  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
    keys = {
      { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Probleme (Projekt)" },
      { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Probleme (Datei)" },
      { "<leader>xs", "<cmd>Trouble symbols toggle<cr>", desc = "Outline / Symbole" },
      { "<leader>xq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix-Liste" },
    },
  },

  -- Klammern und Anführungszeichen automatisch schließen
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },

  -- TODO/FIXME-Kommentare hervorheben und durchsuchen
  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {},
    keys = {
      { "<leader>st", function() Snacks.picker.todo_comments() end, desc = "TODOs suchen" },
    },
  },
}
