# Neovim-Konfiguration

Neovim als VSCode-Ersatz: IntelliSense (LSP + Autovervollständigung), Dateibaum, Tabs,
Projektsuche, Git (Diff-Ansicht, Lazygit, Blame), Debugger, Terminal und austauschbare Themes.
Alle Tastenkürzel stehen in [CHEATSHEET.md](CHEATSHEET.md). In Neovim findest du die Konfigurationsdateien
(auch das Cheat Sheet) mit `Leertaste f c`, alle Kürzel durchsuchbar mit `Leertaste s k`.

## Installation

Diese Config ist Teil von **windows-dev-shell** und wird von dessen `install.ps1` eingerichtet.
`%LOCALAPPDATA%\nvim` ist eine Verknüpfung (Junction) auf diesen Ordner `config/nvim`.
Der Installer bringt alles mit, was die Config braucht (siehe `packages/scoop.txt`):
Neovim, Node.js, ripgrep, fd, lazygit, Python, Java 21, zig als C-Compiler für Treesitter,
die tree-sitter-CLI und die FiraCode Nerd Font. Danach holt er alle Plugins in **genau den
Versionen aus `lazy-lock.json`**.

Language Server, Formatter und Debugger (Mason) installieren sich beim ersten `nvim`-Start
selbst, das dauert ein paar Minuten (`:Mason` zeigt den Fortschritt).

Am besten startest du `nvim` aus der MSYS2-Shell (Windows-Terminal-Profil "MSYS2 UCRT64"):
`:!`-Befehle und das integrierte Terminal (`Ctrl+\`) nutzen dann die MSYS2-bash. Aus der
Git Bash gestartet wird deren bash verwendet, sonst PowerShell (siehe `lua/config/options.lua`).

Linux/macOS: Den Ordner nach `~/.config/nvim` kopieren oder verlinken und die Programme oben
mit dem Paketmanager installieren. Der Python-Debugger-Pfad in `lua/plugins/debug.lua` ist auf
Windows zugeschnitten.

## Änderungen zwischen Rechnern abgleichen

Die Config wird im Repo windows-dev-shell gepflegt:

```powershell
cd $HOME\windows-dev-shell
git pull                                 # Änderungen holen
nvim --headless "+Lazy! restore" +qa     # Plugins auf den Stand von lazy-lock.json bringen
```

Plugins aktualisiert (`:Lazy` → `U`)? Dann `config/nvim/lazy-lock.json` mit committen, damit
der andere Rechner dieselben Versionen bekommt.

## Aufbau

| Datei | Inhalt |
|---|---|
| `init.lua` | Einstieg |
| `lua/config/options.lua` | Grundeinstellungen (Zeilennummern, Maus, Zwischenablage, Shell: MSYS2-/Git-bash oder PowerShell) |
| `lua/config/keymaps.lua` | Allgemeine Tastenkürzel |
| `lua/config/theme.lua` | Merkt sich das gewählte Theme |
| `lua/plugins/lsp.lua` | Language Server und Autovervollständigung |
| `lua/plugins/ui.lua` | Suche, Terminal, Tabs, Statusleiste, Startseite |
| `lua/plugins/git.lua` | Diff-Ansicht (Branches/Commits vergleichen) |
| `lua/plugins/markdown.lua` | Markdown formatiert anzeigen und Browser-Vorschau |
| `lua/plugins/debug.lua` | Debugger (Python, JavaScript/TypeScript) |
| `lua/plugins/colorschemes.lua` | Themes (`Leertaste f t` zum Wechseln) |
| `lazy-lock.json` | Genaue Plugin-Versionen |
