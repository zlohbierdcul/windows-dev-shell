# Installation im Detail

## Voraussetzungen

- Windows 11 (oder Windows 10 ab 1809 ohne Docker-Teil)
- Internetzugang zu GitHub, scoop.sh, repo.msys2.org und download.docker.com. Ein Firmen-Proxy muss diese Hosts durchlassen.
- Für Docker: **WSL2** in einer aktuellen Version. Prüfen mit `wsl --version`, aktualisieren mit `wsl --update`.
  Falls WSL fehlt: einmalig `wsl --install --no-distribution` in einer **Administrator**-PowerShell ausführen und neu starten.
- PowerShell-Skripte müssen laufen dürfen:
  ```powershell
  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
  ```
  Falls eine Gruppenrichtlinie das verbietet: `powershell -ExecutionPolicy Bypass -File .\install.ps1`

## Ablauf von `install.ps1`

Das Skript läuft als **normaler Benutzer**. Schritte, die Adminrechte brauchen (MSYS2-Installer), fragen per UAC nach. Jeder Schritt ist idempotent, ein zweiter Lauf ändert nur, was fehlt.

### 1. Scoop und CLI-Tools (`packages/scoop.txt`)

- Installiert Scoop nach `~\scoop`, falls es noch nicht da ist.
- Installiert git nur, wenn keines gefunden wird. Ein vorhandenes Git for Windows wird weiterverwendet.
- Fügt fehlende Buckets hinzu (`extras`, `nerd-fonts`) und installiert alle Einträge.
- `docker-compose` und `docker-buildx` legen sich selbst als CLI-Plugins in `~\.docker\cli-plugins` ab.
- Einträge mit Zusatz `if-missing:<befehl>` (bzw. `if-font-missing:<präfix>`) werden übersprungen, wenn das Programm (die Schrift) schon anderweitig installiert ist.
- Einträge, die auf `.json` enden, sind Scoop-Manifeste im Repo (`packages/scoop-manifests/`) für Programme, die in keinem Bucket stehen, z. B. `docker-credential-wincred`. `update.ps1` aktualisiert sie wie alle anderen, sobald das Manifest per `git pull` eine neue Version hat.

### 2. MSYS2 (`packages/msys2.txt`)

- Installiert MSYS2 per `winget install MSYS2.MSYS2` nach `C:\msys64`. Andere Pfade sind möglich (`-Msys2Root`), dann musst du MSYS2 dort vorher selbst installieren.
- Setzt `db_home: env windows cygwin desc` in `etc\nsswitch.conf`, damit HOME = Windows-Profil ist. Das Original wird als `nsswitch.conf.orig` gesichert.
- Aktualisiert MSYS2 mit `pacman -Syuu` in zwei Durchläufen: Der erste aktualisiert den Kern und beendet sich, der zweite den Rest.
- Installiert die Paketliste mit `pacman -S --needed`.

### 3. Konfiguration (`config/`)

Es wird nichts kopiert. Alles zeigt in das Repo, deshalb genügt später ein `git pull`.

| Ziel | Mechanismus |
|---|---|
| `~/.bashrc` | Markierter Block (`# >>> windows-dev-shell >>>`) **ganz oben** lädt `config/bash/bashrc` (deine Aliase, Angular-Completion, starship-Prompt aus `config/starship/starship.toml`). Der Rest der Datei bleibt unangetastet und wird danach ausgeführt; dort steht nur noch Rechnerspezifisches. |
| `~/.bash_profile` | Block, der `~/.bashrc` lädt. Wird nur angelegt, wenn die Datei das nicht schon tut. |
| `%LOCALAPPDATA%\nvim` | Junction auf `config/nvim` (deine Neovim-Config), danach `Lazy! restore` für die Plugins aus `lazy-lock.json`. Eine vorhandene Config wird vorher nach `nvim.bak-<Zeitstempel>` verschoben; ist sie ein eigenes Git-Repo, nur mit `-ReplaceNvimConfig`. Details: [04-neovim.md](04-neovim.md). |
| Windows Terminal | Profil-Fragment in `%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\windows-dev-shell\`. In `settings.json` wird nur `defaultProfile` auf dieses Profil gesetzt, vorher wird eine Sicherung `settings.json.bak-<Zeitstempel>` angelegt. |
| WezTerm (optional) | Nur wenn installiert: Benutzervariable `WEZTERM_CONFIG_FILE` zeigt auf `config/wezterm/wezterm.lua` |
| Variablen | `DEVSHELL_MSYS2_ROOT`, `DEVSHELL_DOCKER_DISTRO` |

> **Wichtig:** Das Repo ist nach der Installation verlinkt. Wenn du es verschiebst, führe `.\install.ps1 -SkipScoop -SkipMsys2 -SkipDocker` neu aus.

### 4. Docker

Siehe [05-docker.md](05-docker.md) für die Details. Kurz:

1. `wsl --install Ubuntu-24.04 --name docker-engine --no-launch`
2. `/etc/wsl.conf` mit systemd, Laufwerken unter `/c` und root als Standardbenutzer, danach Neustart der Distro
3. Docker Engine aus dem offiziellen apt-Repo, TLS-Zertifikate, Listener auf `127.0.0.1:2376`
4. Client-Zertifikate nach `~\.docker\wsl-engine`, docker context `wsl-engine` aktivieren
5. `COMPOSE_CONVERT_WINDOWS_PATHS=1` und ein Autostart-Eintrag im Autostart-Ordner

## Parameter

| Parameter | Standard | Bedeutung |
|---|---|---|
| `-Msys2Root` | `C:\msys64` | MSYS2-Installationsort |
| `-DockerDistro` | `docker-engine` | Name der Docker-WSL-Distro |
| `-DockerBaseDistro` | `Ubuntu-24.04` | Basis (`wsl --list --online`) |
| `-NvimConfigRepo` | – | Andere Neovim-Config klonen statt `config/nvim` zu verlinken |
| `-ReplaceNvimConfig` | – | Eine vorhandene, per Git gepflegte Neovim-Config sichern und durch `config/nvim` ersetzen |
| `-SkipScoop`, `-SkipMsys2`, `-SkipConfig`, `-SkipDocker` | – | Einzelne Schritte auslassen |
| `-NoDockerAutostart` | – | Engine nicht bei der Anmeldung starten |

## Auf einem weiteren Rechner

1. Das Repo auf einen eigenen Git-Server legen (GitLab, GitHub, Azure DevOps).
2. Auf dem neuen Rechner: Execution Policy setzen, klonen, `.\install.ps1` ausführen.
3. Rechnerspezifisches gehört **nicht** ins Repo, sondern unter den Block in `~/.bashrc` oder in `~/.bashrc.local`.

## Neben einer bestehenden Git-Bash-Installation

- Git for Windows bleibt installiert und wird weiter genutzt (git.exe, Credential Manager).
- Git Bash lädt dieselbe `~/.bashrc` und bekommt damit dieselbe Config. Die Datei ist so geschrieben, dass sie in beiden funktioniert.
- Ist Neovim schon per MSI installiert (`C:\Program Files\Neovim`), liegen danach zwei Versionen vor. Die MSI-Version steht im System-PATH vorn. Deinstalliere sie, damit die Scoop-Version greift.

## Deinstallation

```powershell
.\uninstall.ps1                       # Config-Verknüpfungen, Variablen, docker context, Autostart
.\uninstall.ps1 -RemoveDockerDistro   # zusätzlich die Docker-Distro inkl. ALLER Images und Volumes
```

Bewusst **nicht** automatisch entfernt:

| Was | Manuell |
|---|---|
| Scoop-Apps | `scoop uninstall <app>`, oder komplett: `scoop uninstall scoop` |
| MSYS2 | Apps & Features → MSYS2, oder `winget uninstall MSYS2.MSYS2` |
| `db_home` in `nsswitch.conf` | Aus `C:\msys64\etc\nsswitch.conf.orig` zurückkopieren |
| Backups | `~\.bashrc`-Inhalt bleibt erhalten. `%LOCALAPPDATA%\nvim.bak-*` nach Bedarf zurückbenennen. |
