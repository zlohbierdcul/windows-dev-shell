# Architektur und Entscheidungen

## Ziel

- Die Shell soll sich so Unix-nativ wie möglich anfühlen: bash, coreutils, Pipes, `find`, `sed`, `awk`, `make`.
- Neovim ist der Editor.
- Die Projekte bleiben im Windows-Dateisystem (z. B. `C:\configuration-ide\...`), weil Windows-Programme wie IDE, Build und Tools mit denselben Dateien arbeiten.
- Die Einrichtung ist reproduzierbar und mit einem Befehl auf jedem Rechner möglich.

## Warum nicht alles in WSL2?

WSL2 ist ein echtes Linux und damit die Unix-nativste Option, solange Projekt, Shell, Editor und Toolchain **komplett** in WSL liegen. Bei Projekten im Windows-Dateisystem gibt es zwei Probleme:

1. **Dateizugriff über `/mnt/c` ist langsam.** Er läuft über das 9P-Protokoll. Das Tippen in Neovim merkt man nicht, aber alles, was viele Dateien anfasst: `git status`, ripgrep/Telescope, LSP-Indexierung. Das ist oft um ein Vielfaches langsamer.
2. **Es gibt kein inotify für Änderungen von der Windows-Seite.** Wenn ein Windows-Programm eine Datei unter `/mnt/c` ändert, bekommen LSP-Server und File-Watcher in WSL das nicht mit.

Umgekehrt ist es genauso: Projekte im WSL-Dateisystem sind für Windows-Programme über `\\wsl.localhost\...` langsam.

## Gewählter Aufbau

```
┌──────────────────────── Windows ─────────────────────────┐
│                                                          │
│  Windows Terminal ──► MSYS2 bash (UCRT64)                │
│               ├─ coreutils, sed, awk, make, gcc (pacman) │
│               ├─ nvim, rg, fd, fzf, git ... (native .exe) │
│               └─ docker.exe ──TLS──┐                     │
│                                    │ tcp 127.0.0.1:2376  │
│  Projekte: C:\... (NTFS/Dev Drive) │                     │
│                                    ▼                     │
│              ┌──── WSL2-Distro "docker-engine" ────┐     │
│              │ systemd ─► dockerd + containerd     │     │
│              │ Windows-Laufwerke unter /c, /d      │     │
│              └─────────────────────────────────────┘     │
└──────────────────────────────────────────────────────────┘
```

### MSYS2 statt Git Bash

Git Bash ist ein abgespecktes MSYS2: gleiche Laufzeitumgebung, aber ohne Paketmanager. Mit dem vollen MSYS2 kommen dazu:

- `pacman` mit tausenden Paketen, darunter gcc, make, man-pages und rsync,
- die Umgebung **UCRT64**, die MSYS2 empfiehlt. Programme daraus sind normale Windows-Programme mit der modernen Universal-C-Runtime.

### Native Tools statt MSYS2-Ports

Prozessstarts und Dateisystemzugriffe über die POSIX-Emulation von MSYS2 sind teuer. Werkzeuge, die viele Dateien durchlaufen, kommen deshalb als native Windows-Builds über **Scoop**: ripgrep, fd, fzf, git, Neovim, starship. Der PATH ist so sortiert:

1. `/usr/bin` (MSYS2: coreutils, bash, ...)
2. `/ucrt64/bin` (gcc und Co.)
3. Windows-PATH (Scoop-Shims, docker.exe, ...), über `MSYS2_PATH_TYPE=inherit`

Damit gewinnt z. B. MSYS2-`find` gegen das gleichnamige `find.exe` von Windows.

### Gemeinsames HOME

`db_home: env windows cygwin desc` in `C:\msys64\etc\nsswitch.conf` setzt HOME auf `C:\Users\<name>`. Das ist dieselbe Einstellung wie bei Git for Windows. `env` nimmt das Windows-Profil (`%USERPROFILE%`). `windows` allein reicht bei Domänenkonten nicht, denn ohne im AD hinterlegtes Home-Verzeichnis fällt MSYS2 dann auf `/home/<name>` zurück. `~/.gitconfig`, `~/.ssh`, `~/.bashrc` und `~/.docker` sind dadurch dieselben Dateien wie für Git for Windows, PowerShell und native Tools. Es gibt nur eine Konfiguration.

### Docker: Engine in WSL2, CLI nativ

Linux-Container brauchen auf Windows immer einen Linux-Kernel, also eine VM. Gewählt ist eine **eigene, schlanke WSL2-Distro** mit der Open-Source-Docker-Engine. Docker Desktop ist es nicht, weil es in größeren Firmen lizenzpflichtig ist und eine GUI mitbringt, die hier nicht gebraucht wird.

- Das **docker-CLI ist ein natives Windows-Programm** (Scoop). Es funktioniert in MSYS2, PowerShell, Neovim und in jeder IDE.
- Die Engine lauscht nur auf `127.0.0.1:2376`, und zwar mit **gegenseitiger TLS-Authentifizierung**. Ohne das Client-Zertifikat aus `~/.docker/wsl-engine` kann kein anderer lokaler Prozess (und keine Webseite per DNS-Rebinding) den Daemon steuern.
- Die Distro hängt die Windows-Laufwerke unter **`/c`, `/d`, ...** ein, also unter denselben Pfaden wie MSYS2. `docker run -v "$(pwd):/app"` aus der MSYS2-Shell zeigt damit auf denselben Ordner.

Details: [05-docker.md](05-docker.md).

## Wann doch WSL2 als Hauptumgebung?

Wenn ein Projekt **komplett** in Linux leben kann (Build, Tests und Tools laufen unter Linux, keine Windows-IDE greift auf die Dateien zu), ist WSL2 mit dem Projekt im Linux-Dateisystem schneller und noch Unix-näher. Beides lässt sich kombinieren: Die Docker-Distro ist davon unabhängig, und eine normale Ubuntu-Distro kann daneben existieren.
