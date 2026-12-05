-- ============================================================================
-- GIT-DIFF-ANSICHT (Diffview): Dateiliste links, Vorher/Nachher nebeneinander
--   <leader>gd  aktuelle Änderungen (Arbeitsverzeichnis gegen letzten Commit)
--   <leader>gD  Vergleichen: zwei Branches/Commits/Tags auswählen
--   <leader>gh  Verlauf der aktuellen Datei   <leader>gH  Verlauf des Branches
--   In der Ansicht: Tab/Shift+Tab nächste/vorige Datei · q schließen
-- ============================================================================

local function git_lines(args)
  local r = vim.system(vim.list_extend({ "git" }, args), { text = true }):wait()
  if r.code ~= 0 then
    return nil, vim.trim(r.stderr or "")
  end
  return vim.split(vim.trim(r.stdout), "\n", { trimempty = true })
end

-- Branches, Tags und die letzten Commits zur Auswahl anbieten
local function pick_ref(prompt, extra, cb)
  local items = vim.deepcopy(extra or {})
  local refs, err = git_lines({
    "for-each-ref",
    "--sort=-committerdate",
    "--format=%(refname:short)\t%(committerdate:relative)\t%(subject)",
    "refs/heads",
    "refs/remotes",
    "refs/tags",
  })
  if not refs then
    vim.notify("Kein Git-Repository: " .. err, vim.log.levels.WARN)
    return
  end
  for _, line in ipairs(refs) do
    local ref, date, subject = line:match("^([^\t]*)\t([^\t]*)\t(.*)$")
    if ref and not ref:match("/HEAD$") and ref ~= "origin" then
      table.insert(items, { ref = ref, text = ("%s   (%s) %s"):format(ref, date, subject) })
    end
  end
  for _, line in ipairs(git_lines({ "log", "-n", "300", "--format=%h\t%cr\t%an\t%s" }) or {}) do
    local hash, date, author, subject = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
    if hash then
      table.insert(items, { ref = hash, text = ("Commit %s   (%s, %s) %s"):format(hash, date, author, subject) })
    end
  end
  vim.ui.select(items, {
    prompt = prompt,
    format_item = function(item) return item.text end,
  }, function(choice)
    if choice then
      cb(choice.ref)
    end
  end)
end

local function compare()
  pick_ref("Vergleichen – ALT (Basis): Branch / Commit / Tag", nil, function(base)
    pick_ref("Vergleichen – NEU: Branch / Commit / Tag", {
      { ref = false, text = "» Arbeitsverzeichnis (aktueller Stand inkl. nicht committeter Änderungen)" },
    }, function(target)
      if target then
        vim.cmd(("DiffviewOpen %s..%s"):format(base, target))
      else
        vim.cmd(("DiffviewOpen %s"):format(base))
      end
    end)
  end)
end

local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Diff-Ansicht schließen" } }

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    keys = {
      { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Diff: aktuelle Änderungen" },
      { "<leader>gD", compare, desc = "Diff: Branches/Commits vergleichen" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "Verlauf: aktuelle Datei" },
      { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Verlauf: Branch" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Diff-Ansicht schließen" },
    },
    opts = {
      enhanced_diff_hl = true,
      view = {
        default = { layout = "diff2_horizontal" }, -- alt links, neu rechts
        merge_tool = { layout = "diff3_mixed" },
      },
      keymaps = {
        view = { close },
        file_panel = { close },
        file_history_panel = { close },
      },
    },
  },
}
