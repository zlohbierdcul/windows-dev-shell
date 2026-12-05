-- ============================================================================
-- DEBUGGER (Debug Adapter Protocol) – Tasten wie in VSCode
--   F5 Start/Weiter · Shift+F5 Stopp · F9 Breakpoint · F10 Über · F11 Hinein · Shift+F11 Heraus
--   <leader>d… weitere Befehle (which-key zeigt sie)
--
-- Debugger für weitere Sprachen: :Mason -> nach "debug"/"dap" suchen -> i
-- (Python und JavaScript/TypeScript/Node sind vorinstalliert und vorkonfiguriert.)
-- Eigene Startkonfigurationen: .vscode/launch.json im Projekt wird automatisch gelesen.
-- ============================================================================
return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
        opts = {},
        config = function(_, opts)
          local dap, dapui = require("dap"), require("dapui")
          dapui.setup(opts)
          -- Debug-Oberfläche automatisch öffnen/schließen
          dap.listeners.after.event_initialized["dapui"] = function() dapui.open() end
          dap.listeners.before.event_terminated["dapui"] = function() dapui.close() end
          dap.listeners.before.event_exited["dapui"] = function() dapui.close() end
        end,
      },
      { "theHamsta/nvim-dap-virtual-text", opts = {} }, -- Variablenwerte direkt im Code
      {
        "jay-babu/mason-nvim-dap.nvim",
        dependencies = { "mason-org/mason.nvim" },
        opts = {
          ensure_installed = { "python", "js" },
          automatic_installation = true,
          handlers = {}, -- Standard-Konfiguration für alle installierten Debugger
        },
      },
    },
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "Debug: Start/Weiter" },
      { "<S-F5>", function() require("dap").terminate() end, desc = "Debug: Stopp" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "Debug: Breakpoint" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: Step Over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: Step Into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "Debug: Step Out" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Start/Weiter" },
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Breakpoint" },
      {
        "<leader>dB",
        function() require("dap").set_breakpoint(vim.fn.input("Bedingung: ")) end,
        desc = "Bedingter Breakpoint",
      },
      { "<leader>dC", function() require("dap").run_to_cursor() end, desc = "Bis Cursor ausführen" },
      { "<leader>dl", function() require("dap").run_last() end, desc = "Letzte Konfiguration erneut" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "Stopp" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Debug-Oberfläche an/aus" },
      { "<leader>de", function() require("dapui").eval() end, desc = "Ausdruck auswerten", mode = { "n", "v" } },
      { "<leader>dr", function() require("dap").repl.toggle() end, desc = "REPL" },
    },
    config = function()
      vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })
      local signs = {
        DapBreakpoint = { "●", "DiagnosticError" },
        DapBreakpointCondition = { "◆", "DiagnosticWarn" },
        DapBreakpointRejected = { "○", "DiagnosticError" },
        DapLogPoint = { ".>", "DiagnosticInfo" },
        DapStopped = { "󰁕", "DiagnosticWarn", "DapStoppedLine" },
      }
      for name, s in pairs(signs) do
        vim.fn.sign_define(name, { text = s[1], texthl = s[2], linehl = s[3], numhl = s[3] })
      end

      local dap = require("dap")
      local mason_pkgs = vim.fn.stdpath("data") .. "/mason/packages"

      -- Python: debugpy direkt starten (der .cmd-Wrapper von Mason blockiert auf Windows die Kommunikation)
      dap.adapters.python = {
        type = "executable",
        command = mason_pkgs .. "/debugpy/venv/Scripts/python.exe",
        args = { "-m", "debugpy.adapter" },
      }
      -- Programm mit dem Python des Projekts ausführen (.venv / venv / aktives venv / System)
      local function project_python()
        local cwd = vim.fn.getcwd()
        for _, dir in ipairs({ vim.env.VIRTUAL_ENV, cwd .. "/.venv", cwd .. "/venv" }) do
          if dir and vim.fn.executable(dir .. "/Scripts/python.exe") == 1 then
            return dir .. "/Scripts/python.exe"
          end
        end
        return vim.fn.exepath("python")
      end
      for _, cfg in ipairs(dap.configurations.python or {}) do
        cfg.pythonPath = cfg.pythonPath or project_python
      end

      -- JavaScript / TypeScript (Node + Chrome) über js-debug-adapter
      local server = vim.fn.stdpath("data") .. "/mason/packages/js-debug-adapter/js-debug/src/dapDebugServer.js"
      for _, adapter in ipairs({ "pwa-node", "pwa-chrome" }) do
        dap.adapters[adapter] = {
          type = "server",
          host = "localhost",
          port = "${port}",
          executable = { command = "node", args = { server, "${port}" } },
        }
      end
      for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
        dap.configurations[ft] = {
          {
            type = "pwa-node",
            request = "launch",
            name = "Node: aktuelle Datei starten",
            program = "${file}",
            cwd = "${workspaceFolder}",
            sourceMaps = true,
          },
          {
            type = "pwa-node",
            request = "attach",
            name = "Node: an Prozess anhängen",
            processId = require("dap.utils").pick_process,
            cwd = "${workspaceFolder}",
            sourceMaps = true,
          },
          {
            type = "pwa-chrome",
            request = "launch",
            name = "Chrome: localhost:4200 (Angular)",
            url = function()
              return vim.fn.input("URL: ", "http://localhost:4200")
            end,
            webRoot = "${workspaceFolder}",
            sourceMaps = true,
          },
        }
      end
    end,
  },
}
