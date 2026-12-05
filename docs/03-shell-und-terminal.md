# Shell und Terminal

## Terminal: WezTerm

WezTerm ist das Hauptterminal: GPU-beschleunigt, Tabs und Splits, per Lua konfigurierbar. Es nutzt ConPTY, dadurch funktionieren native Windows-Programme (python, node, fzf) ohne `winpty`. Mit mintty, dem Standardterminal von MSYS2, wäre das nicht so.

- Config: [`config/wezterm/wezterm.lua`](../config/wezterm/wezterm.lua). WezTerm lädt sie automatisch neu, wenn sie gespeichert wird.
- Startet direkt die MSYS2-UCRT64-bash, ohne den `msys2_shell.cmd`-Umweg über cmd.exe.
- **Rechtsklick auf `+`** in der Tableiste öffnet das Startmenü (MSYS2, PowerShell, Docker-Distro).
- Splits mit den WezTerm-Standards: `Ctrl+Shift+Alt+"` vertikal, `Ctrl+Shift+Alt+%` horizontal.
- Rechnerspezifisches in `~/.wezterm.local.lua`:
  ```lua
  return function(config)
    config.font_size = 13
  end
  ```

**Windows Terminal** bekommt zusätzlich das Profil "MSYS2 UCRT64". Als Standard setzt du es unter Einstellungen → Start → Standardprofil.

## Wie die Shell gestartet wird

```
env.exe MSYSTEM=UCRT64 CHERE_INVOKING=1 MSYS2_PATH_TYPE=inherit /usr/bin/bash --login
```

| Variable | Wirkung |
|---|---|
| `MSYSTEM=UCRT64` | UCRT64-Umgebung: `/ucrt64/bin` im PATH, Compiler für native Programme |
| `CHERE_INVOKING=1` | bleibt im Startverzeichnis statt `cd ~` |
| `MSYS2_PATH_TYPE=inherit` | übernimmt den Windows-PATH (Scoop, docker.exe, ...). Standard wäre ein minimaler PATH. |

Ladereihenfolge: `/etc/profile` → `~/.bash_profile` → `~/.bashrc` → (Block) `config/bash/bashrc` → `~/.bashrc.local`

## Was `config/bash/bashrc` einrichtet

- History: groß, ohne Duplikate, wird sofort geschrieben (mehrere Tabs teilen sie)
- `EDITOR`/`VISUAL` = nvim, `less` als Pager
- Aliase: `ls`/`ll`/`lt` (eza), `vim` → nvim, `lg` → lazygit, `open .` → Explorer
- Integrationen:
  - **starship**: Prompt mit git-Status und Laufzeit. Config: [`config/starship/starship.toml`](../config/starship/starship.toml)
  - **zoxide**: `z projektname` springt in häufig benutzte Ordner
  - **fzf**: `Ctrl+R` durchsucht die History, `Ctrl+T` fügt eine Datei ein, `Alt+C` wechselt in einen Ordner
- Docker-Helfer: `docker` (ohne Pfadumschreibung), `docker-engine`, `dwsl` (siehe [05-docker.md](05-docker.md))

Persönliches gehört in **`~/.bashrc.local`**, nicht ins Repo.

## Pfade zwischen MSYS2 und Windows

| MSYS2 | Windows |
|---|---|
| `/c/Users/me/projekt` | `C:\Users\me\projekt` |
| `~` | `C:\Users\me` (wegen `db_home: windows`) |
| `/usr/bin` | `C:\msys64\usr\bin` |

- Umrechnen: `cygpath -w /c/foo` → `C:\foo`, `cygpath -u 'C:\foo'` → `/c/foo`, `pwd -W` zeigt das aktuelle Verzeichnis im Windows-Format.
- **Automatische Umschreibung:** Beim Start eines nativen Windows-Programms schreibt MSYS2 Argumente, die wie POSIX-Pfade aussehen, in Windows-Pfade um. Meistens ist das genau richtig (`nvim /c/foo/bar.txt`). Wo es stört, schaltest du es pro Aufruf ab:
  ```bash
  MSYS2_ARG_CONV_EXCL='*' programm /nicht/umschreiben
  ```

## Unix-Gefühl: was geht und was nicht

Es funktionieren: bash, Pipes, coreutils, `find`/`xargs`, `sed`/`awk`, `make`, `ssh`, `rsync`, `man`, Shell-Skripte mit Shebang, Job-Control.

Unterschiede zu echtem Linux:

- **Prozessstarts sind langsamer** (fork-Emulation). Skripte mit tausenden Aufrufen externer Programme in Schleifen merken das.
- Symlinks: `ln -s` erzeugt standardmäßig Kopien. Echte Windows-Symlinks bekommst du mit aktiviertem Entwicklermodus und `export MSYS=winsymlinks:nativestrict` in `~/.bashrc.local`.
- Dateirechte (`chmod`) sind auf NTFS nur eingeschränkt abbildbar.
- Kein `inotify`. Watcher in nativen Tools (Neovim, Node, Java) nutzen die Windows-API und funktionieren normal.
