-- Oberfläche: Tabs, Statusleiste, Startseite, Suche, Terminal, Benachrichtigungen
return {
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- Snacks: Datei-/Textsuche (wie Ctrl+P / Ctrl+Shift+F), Terminal, Lazygit,
  -- Startseite, Benachrichtigungen, Einrückungslinien u. v. m.
  {
    "folke/snacks.nvim",
    priority = 900,
    lazy = false,
    opts = {
      bigfile = { enabled = true },
      dashboard = { enabled = true },
      indent = { enabled = true },
      input = { enabled = true },
      notifier = { enabled = true },
      picker = { enabled = true, ui_select = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      words = { enabled = true }, -- markiert gleiche Wörter unter dem Cursor
      terminal = { win = { position = "bottom", height = 0.3 } },
      lazygit = { enabled = true },
    },
    keys = {
      -- Suchen
      { "<C-p>", function() Snacks.picker.files() end, desc = "Datei öffnen (Ctrl+P)" },
      { "<leader><space>", function() Snacks.picker.smart() end, desc = "Datei öffnen (smart)" },
      { "<leader>ff", function() Snacks.picker.files() end, desc = "Dateien" },
      { "<leader>fr", function() Snacks.picker.recent() end, desc = "Zuletzt geöffnet" },
      { "<leader>fb", function() Snacks.picker.buffers() end, desc = "Offene Dateien" },
      { "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Neovim-Config öffnen" },
      { "<leader>fp", function() Snacks.picker.projects() end, desc = "Projekte" },
      { "<leader>ft", function() Snacks.picker.colorschemes() end, desc = "Colortheme wählen" },
      { "<leader>/", function() Snacks.picker.grep() end, desc = "Im Projekt suchen" },
      { "<C-S-f>", function() Snacks.picker.grep() end, desc = "Im Projekt suchen" },
      { "<leader>sg", function() Snacks.picker.grep() end, desc = "Text im Projekt (grep)" },
      { "<leader>sw", function() Snacks.picker.grep_word() end, desc = "Wort unter Cursor suchen", mode = { "n", "x" } },
      { "<leader>sb", function() Snacks.picker.lines() end, desc = "In Datei suchen" },
      { "<leader>sd", function() Snacks.picker.diagnostics() end, desc = "Alle Fehler" },
      { "<leader>sk", function() Snacks.picker.keymaps() end, desc = "Tastenkürzel durchsuchen" },
      { "<leader>sh", function() Snacks.picker.help() end, desc = "Hilfe durchsuchen" },
      { "<leader>sr", function() Snacks.picker.resume() end, desc = "Letzte Suche fortsetzen" },
      { "<leader>:", function() Snacks.picker.command_history() end, desc = "Befehlsverlauf" },
      { "<C-S-p>", function() Snacks.picker.commands() end, desc = "Befehlspalette" },
      { "<leader>sc", function() Snacks.picker.commands() end, desc = "Befehlspalette" },
      -- Git
      { "<leader>gg", function() Snacks.lazygit() end, desc = "Lazygit" },
      { "<leader>gs", function() Snacks.picker.git_status() end, desc = "Git Status" },
      { "<leader>gl", function() Snacks.picker.git_log() end, desc = "Git Log" },
      { "<leader>gB", function() Snacks.gitbrowse() end, desc = "Im Browser öffnen", mode = { "n", "v" } },
      -- Buffer / Terminal / Sonstiges
      { "<leader>bd", function() Snacks.bufdelete() end, desc = "Tab schließen" },
      { "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Andere Tabs schließen" },
      { "<C-\\>", function() Snacks.terminal.toggle(vim.g.term_shell, { env = { CHERE_INVOKING = "1" } }) end, desc = "Terminal", mode = { "n", "t" } },
      { "<C-`>", function() Snacks.terminal.toggle(vim.g.term_shell, { env = { CHERE_INVOKING = "1" } }) end, desc = "Terminal", mode = { "n", "t" } },
      { "<leader>n", function() Snacks.notifier.show_history() end, desc = "Benachrichtigungen" },
      { "<leader>z", function() Snacks.zen() end, desc = "Zen-Modus" },
    },
  },

  -- Tabs oben (offene Dateien)
  {
    "akinsho/bufferline.nvim",
    version = "*",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        diagnostics = "nvim_lsp",
        always_show_bufferline = true,
        close_command = function(n) Snacks.bufdelete(n) end,
        right_mouse_command = function(n) Snacks.bufdelete(n) end,
        offsets = {
          { filetype = "neo-tree", text = "Explorer", highlight = "Directory", text_align = "left", separator = true },
        },
      },
    },
    keys = {
      { "<leader>bp", "<cmd>BufferLineTogglePin<cr>", desc = "Tab anheften" },
      { "<leader>bl", "<cmd>BufferLineCloseLeft<cr>", desc = "Tabs links schließen" },
      { "<leader>br", "<cmd>BufferLineCloseRight<cr>", desc = "Tabs rechts schließen" },
    },
  },

  -- Statusleiste unten
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = {
      options = {
        theme = "auto",
        globalstatus = true,
        component_separators = "|",
        section_separators = { left = "\u{e0b4}", right = "\u{e0b6}" },
        disabled_filetypes = { statusline = { "snacks_dashboard" } },
      },
      sections = {
        lualine_c = { { "filename", path = 1 } },
        lualine_x = {
          { function() return vim.g.autoformat and "󰉼 fmt" or "" end },
          "encoding", "fileformat", "filetype",
        },
      },
      extensions = { "neo-tree", "lazy", "mason", "trouble" },
    },
  },

  -- Zeigt alle Tastenkürzel an, wenn man <leader> drückt und wartet
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "modern",
      spec = {
        { "<leader>b", group = "Tabs/Buffer" },
        { "<leader>c", group = "Code" },
        { "<leader>d", group = "Debug" },
        { "gs", group = "Surround" },
        { "<leader>f", group = "Finden" },
        { "<leader>g", group = "Git" },
        { "<leader>h", group = "Git Hunks" },
        { "<leader>m", group = "Markdown" },
        { "<leader>q", group = "Beenden" },
        { "<leader>s", group = "Suchen" },
        { "<leader>u", group = "Umschalten" },
        { "<leader>w", group = "Fenster" },
        { "<leader>x", group = "Probleme" },
      },
    },
    keys = {
      { "<leader>?", function() require("which-key").show({ global = false }) end, desc = "Kürzel dieses Buffers" },
    },
  },
}
