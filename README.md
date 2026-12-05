# Neovim-Konfiguration

Neovim als VSCode-Ersatz: IntelliSense (LSP + Autovervollständigung), Dateibaum, Tabs,
Projektsuche, Git (Diff-Ansicht, Lazygit, Blame), Debugger, Terminal und austauschbare Themes.
Alle Tastenkürzel stehen in [CHEATSHEET.md](CHEATSHEET.md). In Neovim findest du die Konfigurationsdateien
(auch das Cheat Sheet) mit `Leertaste f c`, alle Kürzel durchsuchbar mit `Leertaste s k`.

## Auf einem neuen Rechner einrichten (Windows)

```powershell
git clone <REPO-URL> "$env:LOCALAPPDATA\nvim"
& "$env:LOCALAPPDATA\nvim\install.ps1"
```

`install.ps1` installiert per winget, was fehlt: Neovim, Git, Node.js, ripgrep, fd, lazygit, Python,
Java 21, einen C-Compiler (zig, falls keine Visual Studio Build Tools da sind), eine Nerd Font und
die tree-sitter-CLI. Danach holt es alle Plugins in **genau den Versionen aus `lazy-lock.json`**.

Danach:

1. Im Terminal eine Nerd Font als Schrift wählen (Windows Terminal: Einstellungen → Profil → Darstellung).
2. `nvim` starten. Language Server, Formatter und Debugger (Mason) installieren sich beim ersten
   Start selbst, das dauert ein paar Minuten (`:Mason` zeigt den Fortschritt).

Linux/macOS: Das Repo nach `~/.config/nvim` klonen und die Programme oben mit dem Paketmanager
installieren. Ein paar Stellen sind auf Windows zugeschnitten (Pfad zur Git Bash und zum
Python-Debugger in `lua/config/options.lua` und `lua/plugins/debug.lua`).

## Änderungen zwischen Rechnern abgleichen

```powershell
cd "$env:LOCALAPPDATA\nvim"
git pull                      # Änderungen holen
nvim --headless "+Lazy! restore" +qa   # Plugins auf den Stand von lazy-lock.json bringen
```

Plugins aktualisiert (`:Lazy` → `U`)? Dann `lazy-lock.json` mit committen, damit der andere
Rechner dieselben Versionen bekommt.

## Aufbau

| Datei | Inhalt |
|---|---|
| `init.lua` | Einstieg |
| `lua/config/options.lua` | Grundeinstellungen (Zeilennummern, Maus, Zwischenablage, Shell) |
| `lua/config/keymaps.lua` | Allgemeine Tastenkürzel |
| `lua/config/theme.lua` | Merkt sich das gewählte Theme |
| `lua/plugins/lsp.lua` | Language Server und Autovervollständigung |
| `lua/plugins/ui.lua` | Suche, Terminal, Tabs, Statusleiste, Startseite |
| `lua/plugins/git.lua` | Diff-Ansicht (Branches/Commits vergleichen) |
| `lua/plugins/debug.lua` | Debugger (Python, JavaScript/TypeScript) |
| `lua/plugins/colorschemes.lua` | Themes (`Leertaste f t` zum Wechseln) |
| `lazy-lock.json` | Genaue Plugin-Versionen |
