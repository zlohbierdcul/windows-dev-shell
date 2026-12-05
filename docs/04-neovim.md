# Neovim

Neovim läuft als **natives Windows-Programm** (Scoop). Es greift direkt auf NTFS zu, ohne 9P-Umweg, und Datei-Watcher sowie LSP-Server funktionieren normal.

## Config

- Ort: `%LOCALAPPDATA%\nvim` (= `~/AppData/Local/nvim`)
- Standard: Junction auf [`config/nvim`](../config/nvim/init.lua). Das ist eine **bewusst minimale** Starter-Config mit Optionen, Clipboard, MSYS2-Shell-Integration und ein paar Keymaps, aber ohne Plugins.
- Eigene Config: `.\install.ps1 -NvimConfigRepo <git-url>` klont sie nach `%LOCALAPPDATA%\nvim`.
- Für eine vollständige IDE-Config empfiehlt sich ein Fork von [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim): eine einzelne, gut kommentierte Datei mit lazy.nvim, Telescope, LSP über Mason, Treesitter und Autocompletion.

## Was unter Windows zu beachten ist

| Thema | Lösung in diesem Setup |
|---|---|
| Clipboard | `win32yank.exe` ist bei Neovim für Windows dabei, `clipboard=unnamedplus` funktioniert direkt |
| `:!cmd`, `:terminal`, `system()` | Wird nvim aus der MSYS2-Shell gestartet, nutzt es MSYS2-bash (siehe `init.lua`). Sonst bleibt cmd.exe aktiv. |
| Treesitter-Parser | Brauchen einen C-Compiler und die `tree-sitter`-CLI: gcc kommt aus MSYS2 (`/ucrt64/bin`), die CLI aus Scoop. Deshalb **nvim aus der MSYS2-Shell starten**, damit gcc im PATH ist. |
| LSP-Server (Mason) | Mason lädt Server herunter und braucht dafür je nach Server `node`/`npm` (Scoop: nodejs-lts), `unzip` und `tar`. Für Java (jdtls) ist ein JDK nötig, etwa per `scoop install temurin21-jdk` aus dem java-Bucket. |
| Telescope/fzf-lua | Nutzen `rg` und `fd` (Scoop). Die Datei `config/ripgrep/ripgreprc` sorgt für `/` als Pfadtrenner. |
| Zeilenenden | `fileformats=unix,dos`: Neue Dateien bekommen LF, CRLF-Dateien bleiben CRLF |
| Nerd-Font-Icons | JetBrainsMono Nerd Font ist installiert und in WezTerm eingestellt |

## Gesundheitscheck

```
:checkhealth
```

Typische Meldungen und was sie bedeuten:

- *"tree-sitter executable not found"*: Ist die Scoop-Installation durchgelaufen? (`tree-sitter --version`)
- *"No C compiler found"*: nvim wurde nicht aus der MSYS2-Shell gestartet, oder `mingw-w64-ucrt-x86_64-gcc` fehlt.
- *Python/Perl/Ruby provider*: sind optional und können ignoriert werden.

## Alternativ: Neovim aus Windows Terminal oder dem Explorer

Funktioniert ebenfalls, nur ohne MSYS2-PATH. Dann fehlt gcc für Treesitter-Parser, die noch nicht kompiliert sind. Bereits kompilierte Parser laufen weiter.
