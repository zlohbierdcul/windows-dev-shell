# windows-dev-shell

Eine möglichst Unix-nahe Entwicklungsumgebung auf Windows, **ohne** die Projekte nach WSL zu verlagern. Sie ist reproduzierbar und lässt sich mit einem Befehl auf jedem Rechner einrichten.

| Baustein | Lösung |
|---|---|
| Shell | **MSYS2 (UCRT64)** mit bash, coreutils, pacman und gcc. HOME ist das Windows-Profil. |
| CLI-Tools | Native Windows-Builds per **Scoop**: ripgrep, fd, fzf, eza, bat, zoxide, delta, lazygit, lazydocker, starship |
| Editor | **Neovim** nativ für Windows, mit tree-sitter-CLI und Node für LSP-Server |
| Terminal | **Windows Terminal** mit dem Profil "MSYS2 UCRT64" als Standard. WezTerm ist optional. |
| Docker | **Docker Engine in einer eigenen WSL2-Distro**. `docker.exe` läuft nativ unter Windows und ist per TLS auf `127.0.0.1:2376` verbunden. |

Warum dieser Aufbau und nicht WSL2 für alles? Das steht in [docs/01-architektur.md](docs/01-architektur.md).

## Schnellstart

In einer **normalen** PowerShell, nicht als Administrator:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
git clone <repo-url> $HOME\windows-dev-shell
cd $HOME\windows-dev-shell
.\install.ps1
```

Danach alle Terminals schließen und **Windows Terminal** öffnen. Es startet direkt mit MSYS2. Ohne git auf dem Rechner holst du das Repo als ZIP oder installierst git vorher mit `winget install --id Git.Git`.

Ohne WSL2 läuft alles außer Docker durch. Für Docker richtest du WSL einmalig als Administrator ein (`wsl --install --no-distribution`), startest neu und führst `.\install.ps1` noch einmal aus.

## Alltag

| Aufgabe | Befehl |
|---|---|
| Alles aktualisieren (Scoop, pacman, apt in der Docker-Distro) | `.\update.ps1` |
| Config-Änderungen aus dem Repo übernehmen | `git pull` genügt, weil alles in das Repo verlinkt ist |
| Neue Pakete aus `packages\*.txt` installieren | `.\install.ps1` erneut ausführen (idempotent) |
| Docker-Engine starten, stoppen, Status zeigen | `docker-engine start\|stop\|status` (in bash) |
| Entfernen | `.\uninstall.ps1` (siehe [Deinstallation](docs/02-installation.md#deinstallation)) |

## Aufbau des Repos

```
install.ps1 / update.ps1 / uninstall.ps1   Einstiegspunkte
packages/scoop.txt                          native Windows-Tools (Scoop)
packages/msys2.txt                          MSYS2-Pakete (pacman)
config/bash/bashrc                          gemeinsame bash-Config (oben in ~/.bashrc geladen)
config/nvim/                                deine Neovim-Config (Junction nach %LOCALAPPDATA%\nvim)
config/windows-terminal/                    Profil "MSYS2 UCRT64" für Windows Terminal
config/wezterm/wezterm.lua                  optional: WezTerm (über WEZTERM_CONFIG_FILE)
config/starship/, config/ripgrep/           Prompt, ripgrep-Defaults
scripts/                                    Installationslogik (PowerShell) und Docker-Setup (bash)
docs/                                       Dokumentation
```

## Dokumentation

1. [Architektur und Entscheidungen](docs/01-architektur.md)
2. [Installation im Detail](docs/02-installation.md)
3. [Shell und Terminal](docs/03-shell-und-terminal.md)
4. [Neovim](docs/04-neovim.md)
5. [Docker](docs/05-docker.md)
6. [Performance (Dev Drive, Defender)](docs/06-performance.md)
7. [Troubleshooting](docs/07-troubleshooting.md)
