-- Ordner-Baum (Explorer-Seitenleiste wie in VSCode)
-- Ctrl+B / <leader>e: ein/aus.  Im Baum: a = neu, d = löschen, r = umbenennen,
-- c = kopieren, m = verschieben, H = versteckte Dateien, ? = Hilfe
return {
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    lazy = false,
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      "nvim-tree/nvim-web-devicons",
    },
    keys = {
      { "<C-b>", "<cmd>Neotree toggle reveal<cr>", desc = "Explorer an/aus" },
      { "<leader>e", "<cmd>Neotree toggle reveal<cr>", desc = "Explorer an/aus" },
      { "<leader>E", "<cmd>Neotree focus<cr>", desc = "Explorer fokussieren" },
      { "<leader>ge", "<cmd>Neotree float git_status<cr>", desc = "Git-Änderungen (Baum)" },
    },
    opts = {
      close_if_last_window = true,
      popup_border_style = "rounded",
      sources = { "filesystem", "buffers", "git_status" },
      source_selector = { winbar = true }, -- Reiter: Dateien | Buffer | Git
      window = {
        width = 34,
        mappings = {
          ["<space>"] = "none", -- Leertaste bleibt Leader
          ["l"] = "open",
          ["h"] = "close_node",
        },
      },
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        hijack_netrw_behavior = "open_current",
        filtered_items = {
          visible = true, -- versteckte Dateien ausgegraut anzeigen
          hide_dotfiles = false,
          hide_gitignored = false,
          never_show = { ".git" },
        },
      },
    },
  },
}
