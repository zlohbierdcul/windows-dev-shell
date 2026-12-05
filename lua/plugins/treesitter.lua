-- Syntax-Highlighting, Einrückung und Folding über Treesitter.
-- Parser für neue Sprachen werden beim Öffnen einer Datei automatisch installiert.
local ensure = {
  "lua", "vim", "vimdoc", "query", "markdown", "markdown_inline",
  "javascript", "typescript", "tsx", "html", "css", "scss", "json", "yaml", "toml", "xml",
  "java", "python", "powershell", "bash", "sql", "regex", "diff",
  "gitcommit", "git_rebase", "gitignore", "angular",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      ts.setup({})
      ts.install(ensure)

      local available = {}
      for _, lang in ipairs(ts.get_available()) do
        available[lang] = true
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(ev)
          local lang = vim.treesitter.language.get_lang(ev.match)
          if not lang then return end

          local function start()
            if pcall(vim.treesitter.start, ev.buf, lang) then
              vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
          end

          if vim.list_contains(ts.get_installed(), lang) then
            start()
          elseif available[lang] then
            -- Parser fehlt noch: installieren und danach aktivieren
            ts.install({ lang }):await(function()
              vim.schedule(function()
                if vim.api.nvim_buf_is_valid(ev.buf) then start() end
              end)
            end)
          end
        end,
      })
    end,
  },
}
