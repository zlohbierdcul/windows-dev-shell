-- Navigation, Textobjekte, schönere Meldungen, Sessions
return {
  -- Flash: überall auf dem Bildschirm hinspringen.
  -- s + 1-2 Buchstaben -> Sprungmarke tippen.  S = Treesitter-Block auswählen
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash: springen" },
      { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash: Block auswählen" },
      { "r", mode = "o", function() require("flash").remote() end, desc = "Flash: Remote" },
      { "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Flash: Treesitter-Suche" },
      { "<c-s>", mode = { "c" }, function() require("flash").toggle() end, desc = "Flash in Suche an/aus" },
    },
  },

  -- mini.ai: bessere Textobjekte, z. B. "vif" = Funktionsinhalt markieren, "daa" = Argument löschen
  {
    "nvim-mini/mini.ai",
    event = "VeryLazy",
    dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
    config = function()
      local ai = require("mini.ai")
      ai.setup({
        n_lines = 500,
        custom_textobjects = {
          f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }), -- Funktion
          c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }), -- Klasse
          o = ai.gen_spec.treesitter({
            a = { "@block.outer", "@conditional.outer", "@loop.outer" },
            i = { "@block.inner", "@conditional.inner", "@loop.inner" },
          }),
        },
      })
    end,
  },
  -- Treesitter-Queries für mini.ai (Funktion/Klasse/Block)
  { "nvim-treesitter/nvim-treesitter-textobjects", branch = "main", lazy = true },

  -- mini.surround: Klammern/Anführungszeichen um Text hinzufügen/ändern/löschen
  -- gsa = hinzufügen (z. B. gsaiw" ), gsd = löschen (gsd" ), gsr = ersetzen (gsr"' )
  {
    "nvim-mini/mini.surround",
    event = "VeryLazy",
    opts = {
      mappings = {
        add = "gsa", delete = "gsd", find = "gsf", find_left = "gsF",
        highlight = "gsh", replace = "gsr", update_n_lines = "gsn",
      },
    },
  },

  -- Noice: Befehlszeile als Popup, schönere Meldungen
  {
    "folke/noice.nvim",
    event = "VeryLazy",
    dependencies = { "MunifTanjim/nui.nvim" },
    opts = {
      lsp = {
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
        },
        signature = { enabled = false }, -- macht blink.cmp
      },
      presets = {
        bottom_search = true,
        command_palette = true,
        long_message_to_split = true,
        lsp_doc_border = true,
      },
      routes = {
        -- "geschrieben"-Meldungen nicht als Popup
        { filter = { event = "msg_show", find = "%d+B written" }, opts = { skip = true } },
      },
    },
    keys = {
      { "<leader>sn", "<cmd>Noice pick<cr>", desc = "Meldungsverlauf" },
    },
  },

  -- Persistence: speichert offene Dateien/Fenster pro Projektordner
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
    init = function()
      -- Explorer vor dem Speichern schließen, sonst wird er als leerer Buffer wiederhergestellt
      vim.api.nvim_create_autocmd("User", {
        pattern = "PersistenceSavePre",
        callback = function() pcall(vim.cmd, "Neotree close") end,
      })
    end,
    keys = {
      { "<leader>qs", function() require("persistence").load() end, desc = "Session wiederherstellen" },
      { "<leader>qS", function() require("persistence").select() end, desc = "Session auswählen" },
      { "<leader>ql", function() require("persistence").load({ last = true }) end, desc = "Letzte Session" },
      { "<leader>qd", function() require("persistence").stop() end, desc = "Session nicht speichern" },
    },
  },
}
