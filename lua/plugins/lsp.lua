-- ============================================================================
-- INTELLISENSE: Language Server (LSP) + Autovervollständigung
--
-- Mason installiert Language Server automatisch. Weitere hinzufügen:
--   :Mason  -> Server suchen -> "i" drücken   (oder unten in ensure_installed eintragen)
-- Installierte Server werden automatisch aktiviert.
-- ============================================================================

-- Server, die automatisch installiert werden
local servers = {
  "lua_ls", -- Lua (Neovim-Config)
  "ts_ls", -- TypeScript / JavaScript
  "angularls", -- Angular-Templates
  "html",
  "cssls",
  "jsonls",
  "yamlls",
  "lemminx", -- XML
  "pyright", -- Python
  "jdtls", -- Java (nutzt dein JDK 21)
  "marksman", -- Markdown
  "powershell_es", -- PowerShell
}

-- Formatter/Tools, die automatisch installiert werden
local tools = { "prettier", "stylua" }

return {
  -- Lua-Unterstützung für die Neovim-Config selbst
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = { library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } } },
  },

  {
    "mason-org/mason.nvim",
    lazy = false, -- früh laden, damit installierte Tools im PATH sind
    opts = { ui = { border = "rounded" } },
  },

  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = "VeryLazy",
    opts = { ensure_installed = tools },
  },

  {
    "mason-org/mason-lspconfig.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig", -- liefert die fertigen Server-Konfigurationen
      "saghen/blink.cmp",
    },
    opts = {
      ensure_installed = servers,
      automatic_enable = true,
    },
    config = function(_, opts)
      -- Fähigkeiten der Autovervollständigung an alle Server melden
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      vim.lsp.config("lua_ls", {
        settings = { Lua = { completion = { callSnippet = "Replace" }, hint = { enable = true } } },
      })

      -- Angular-Server nur in echten Angular-Projekten (angular.json / nx.json) und nur für Templates.
      -- Die Autovervollständigung wartet auf ALLE Server: hängt der Angular-Server in einer .ts-Datei
      -- (außerhalb von Angular-Projekten antwortet er nie, beim Projektstart erst nach ~10 s),
      -- kommen auch die TypeScript-Vorschläge nicht. In .ts-Dateien übernimmt ts_ls allein.
      vim.lsp.config("angularls", {
        workspace_required = true,
        filetypes = { "html", "htmlangular" },
      })

      -- PowerShell-LSP: pwsh (PowerShell 7) nehmen, falls vorhanden, sonst Windows PowerShell 5.1.
      -- Standard ist "pwsh"; fehlt das, liefert die Server-Config kein RPC und Neovim stürzt beim Öffnen von .ps1 ab.
      vim.lsp.config("powershell_es", {
        shell = vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell.exe",
      })

      require("mason-lspconfig").setup(opts)

      -- Fehleranzeige
      vim.diagnostic.config({
        severity_sort = true,
        underline = true,
        update_in_insert = false,
        virtual_text = { spacing = 2, prefix = "●" },
        float = { border = "rounded", source = true },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "\u{f057} ",
            [vim.diagnostic.severity.WARN] = "\u{f071} ",
            [vim.diagnostic.severity.INFO] = "\u{f05a} ",
            [vim.diagnostic.severity.HINT] = "󰌵 ",
          },
        },
      })

      -- Tastenkürzel, sobald ein Language Server an einer Datei hängt
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
        callback = function(ev)
          local function map(keys, fn, desc, mode)
            vim.keymap.set(mode or "n", keys, fn, { buffer = ev.buf, desc = desc })
          end
          local pick = function(name) return function() Snacks.picker[name]() end end

          map("gd", pick("lsp_definitions"), "Gehe zu Definition")
          map("<F12>", pick("lsp_definitions"), "Gehe zu Definition")
          map("gD", vim.lsp.buf.declaration, "Gehe zu Deklaration")
          map("gr", pick("lsp_references"), "Referenzen")
          map("<S-F12>", pick("lsp_references"), "Referenzen")
          map("gI", pick("lsp_implementations"), "Implementierungen")
          map("gy", pick("lsp_type_definitions"), "Typdefinition")
          map("K", function() vim.lsp.buf.hover({ border = "rounded" }) end, "Doku anzeigen (Hover)")
          map("<C-k>", function() vim.lsp.buf.signature_help({ border = "rounded" }) end, "Signatur", "i")
          map("<F2>", vim.lsp.buf.rename, "Umbenennen")
          map("<leader>cr", vim.lsp.buf.rename, "Umbenennen")
          map("<leader>ca", vim.lsp.buf.code_action, "Code-Aktionen / Quick Fix", { "n", "v" })
          map("<C-.>", vim.lsp.buf.code_action, "Code-Aktionen / Quick Fix", { "n", "v" })
          map("<leader>ss", pick("lsp_symbols"), "Symbole in Datei")
          map("<leader>sS", pick("lsp_workspace_symbols"), "Symbole im Projekt")

          -- Inlay Hints standardmäßig an, wenn der Server sie kann
          local client = vim.lsp.get_client_by_id(ev.data.client_id)
          if client and client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
          end
        end,
      })
    end,
  },

  -- Autovervollständigung (Popup beim Tippen)
  -- Tab / Enter = übernehmen, Ctrl+Space = manuell öffnen, Ctrl+N/P oder Pfeile = wählen
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = { "rafamadriz/friendly-snippets" },
    opts = {
      keymap = {
        preset = "super-tab",
        ["<CR>"] = { "accept", "fallback" },
        ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
      },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
        menu = { border = "rounded" },
        list = { selection = { preselect = true, auto_insert = false } },
      },
      signature = { enabled = true, window = { border = "rounded" } },
      sources = {
        default = { "lazydev", "lsp", "path", "snippets", "buffer" },
        providers = {
          lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
        },
      },
      cmdline = { completion = { menu = { auto_show = true } } },
      fuzzy = { implementation = "prefer_rust_with_warning" },
    },
  },
}
