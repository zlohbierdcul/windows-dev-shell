-- Merkt sich das zuletzt gewählte Colortheme und lädt es beim Start wieder.
-- Theme wählen: <leader>ft  (oder :colorscheme <name>)
local M = {}

M.default = "tokyonight-night"
local file = vim.fn.stdpath("state") .. "/colorscheme.txt"

function M.load()
  local name = M.default
  local f = io.open(file, "r")
  if f then
    name = (f:read("*l") or ""):gsub("%s+", "")
    f:close()
  end
  if name == "" or not pcall(vim.cmd.colorscheme, name) then
    pcall(vim.cmd.colorscheme, M.default)
  end

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("persist_colorscheme", { clear = true }),
    callback = function(ev)
      local out = io.open(file, "w")
      if out then
        out:write(ev.match)
        out:close()
      end
    end,
  })
end

return M
