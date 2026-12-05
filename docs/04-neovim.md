# Neovim

Neovim läuft als **natives Windows-Programm** (Scoop). Es greift direkt auf NTFS zu, ohne 9P-Umweg, und Datei-Watcher sowie LSP-Server funktionieren normal.

## Config

Die Neovim-Config liegt **in diesem Repo** unter [`config/nvim`](../config/nvim/README.md) (mit ihrer Git-Historie, per `git subtree` übernommen). Es ist eine vollständige IDE-Config: LSP + Autovervollständigung, Dateibaum, Tabs, Suche, Git, Debugger, Themes. Alle Kürzel stehen in [`config/nvim/CHEATSHEET.md`](../config/nvim/CHEATSHEET.md).

Was `install.ps1` damit macht:

1. `%LOCALAPPDATA%\nvim` wird eine **Junction** auf `config/nvim`. Es wird nichts kopiert: Änderungen an der Config sind sofort Änderungen im Repo.
2. Eine vorhandene Config wird vorher nach `nvim.bak-<Zeitstempel>` verschoben, nie gelöscht.
3. Danach installiert `nvim --headless "+Lazy! restore" +qa` alle Plugins in **genau den Versionen aus `lazy-lock.json`**.
4. Language Server, Formatter und Debugger (Mason) installieren sich beim ersten `nvim`-Start (`:Mason` zeigt den Fortschritt).

Sonderfälle:

| Situation | Verhalten |
|---|---|
| `%LOCALAPPDATA%\nvim` ist ein eigenes Git-Repo | Bleibt unangetastet. Mit `.\install.ps1 -ReplaceNvimConfig` wird es gesichert und durch die Junction ersetzt. |
| Neovim läuft | Der Schritt bricht mit Hinweis ab (offene Dateien verhindern das Verschieben). nvim schließen, Installer erneut starten. |
| Eigene Config aus einem anderen Repo | `.\install.ps1 -NvimConfigRepo <git-url>` klont sie statt der Junction. |

### Änderungen zwischen Rechnern abgleichen

```powershell
cd $HOME\windows-dev-shell
git pull
nvim --headless "+Lazy! restore" +qa     # Plugins auf den Stand von lazy-lock.json
```

Plugins aktualisiert (`:Lazy` → `U`)? Dann `config/nvim/lazy-lock.json` mit committen.

## Was die Config braucht (kommt alles mit `install.ps1`)

| Programm | Wofür | Quelle |
|---|---|---|
| `neovim`, `tree-sitter` | Editor, Treesitter-CLI (Branch `main` kompiliert Parser selbst) | Scoop |
| `zig` | C-Compiler für Treesitter-Parser, auch außerhalb der MSYS2-Shell | Scoop (`if-missing:zig`) |
| `nodejs-lts` | Mason (viele LSP-Server sind npm-Pakete) | Scoop |
| `python` | Python-LSP/Debugger | Scoop (`if-missing:python`) |
| `java/temurin21-jdk` | jdtls (Java-LSP) | Scoop (`if-missing:java`) |
| `ripgrep`, `fd`, `lazygit` | Suche, Dateiauswahl, Git-UI | Scoop |
| FiraCode Nerd Font | Icons | Scoop (`nerd-fonts`) |

`if-missing:<befehl>` in `packages/scoop.txt` heißt: Das Paket wird übersprungen, wenn der Befehl schon anderweitig installiert ist (z. B. ein Python aus dem Installer von python.org). Der Store-Platzhalter `python.exe` aus `WindowsApps` zählt nicht.

## Shell-Integration

[`lua/config/options.lua`](../config/nvim/lua/config/options.lua) wählt die Shell für `:!cmd`, Filter (`:%!sort`), `system()` und das Terminal:

- **nvim aus MSYS2 oder Git Bash gestartet** (`$MSYSTEM` gesetzt): die bash, die im PATH vorne steht, mit den nötigen Windows-Anpassungen (Pfad in Anführungszeichen, Umleitung in gequotete Temp-Dateien, `shelltemp=false`). `C:\Windows\System32\bash.exe` (WSL-Starter) wird nie genommen.
- **Sonst** (Explorer, PowerShell): cmd.exe für `:!`, PowerShell im Terminal.

## Was unter Windows zu beachten ist

| Thema | Lösung in diesem Setup |
|---|---|
| Clipboard | `win32yank.exe` ist bei Neovim für Windows dabei, `clipboard=unnamedplus` funktioniert direkt |
| Telescope/fzf-lua | Nutzen `rg` und `fd`. `config/ripgrep/ripgreprc` sorgt für `/` als Pfadtrenner |
| Zeilenenden | Neue Dateien bekommen LF, CRLF-Dateien bleiben CRLF |
| Nerd-Font-Icons | FiraCode Nerd Font ist im Windows-Terminal-Profil eingestellt |
| Zwei nvim-Installationen | Steht `C:\Program Files\Neovim` (MSI) im PATH vor Scoop, startet die MSI-Version. `Get-Command nvim -All` zeigt beide; die MSI-Version bei Bedarf deinstallieren. |

## Gesundheitscheck

```
:checkhealth
:Lazy
:Mason
```

Typische Meldungen:

- *"tree-sitter executable not found"*: `tree-sitter --version` prüfen (Scoop-Schritt durchgelaufen?).
- *"No C compiler found"*: `zig version` prüfen; in der MSYS2-Shell geht auch gcc aus `/ucrt64/bin`.
- *Perl/Ruby provider*: optional, kann ignoriert werden.
