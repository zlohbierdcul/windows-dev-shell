# Shell und Terminal

## Terminal: Windows Terminal

Windows Terminal ist das Hauptterminal. Es ist auf Windows 11 vorinstalliert, wird über den Store aktualisiert und ist das Referenzterminal für ConPTY. Native Windows-Programme (python, node, fzf) laufen darin ohne `winpty`, anders als in mintty, dem Standardterminal von MSYS2.

- Das Profil **"MSYS2 UCRT64"** kommt als Fragment aus [`config/windows-terminal/`](../config/windows-terminal/msys2-ucrt64.json) und wird als Standardprofil gesetzt.
- Es startet direkt die MSYS2-UCRT64-bash, ohne den `msys2_shell.cmd`-Umweg über cmd.exe.
- Das Profil setzt nur Befehl, Startordner, Icon und Schrift (FiraCode Nerd Font). Farben, Transparenz usw. kommen aus deinen Windows-Terminal-Defaults (Einstellungen → Profile → Standardwerte). Abweichungen für dieses Profil stellst du einfach in der Windows-Terminal-Oberfläche ein; sie werden in `settings.json` gespeichert und vom Fragment nicht überschrieben.
- Nützliche Standardkürzel:
  - `Alt+Shift++` und `Alt+Shift+-`: Bereich teilen
  - `Alt+Pfeil`: zwischen Bereichen wechseln
  - `Ctrl+Shift+T`: neuer Tab
  - `Ctrl+Shift+P`: Befehlspalette

### Windows Terminal oder WezTerm?

Für diesen Aufbau (lokale Shell und Neovim unter Windows) reicht Windows Terminal. Eindeutige Vorteile hat WezTerm nur in diesen Fällen:

| WezTerm-Vorteil | Relevant, wenn ... |
|---|---|
| Eingebauter Multiplexer (Sitzungen trennen und wieder verbinden, SSH-Domains) | du tmux-artig mit dauerhaften Sitzungen arbeiten willst |
| Eine Lua-Config für Windows, macOS und Linux | du auf mehreren Betriebssystemen dasselbe Terminal willst |
| kitty-Tastaturprotokoll | Neovim Tastenkombinationen wie `Ctrl+I` und `Tab` unterscheiden soll |
| Mehr Kontrolle über Schrift-Fallback und Ligaturen | du sehr spezielle Schriftwünsche hast |

Dagegen spricht: Die letzte stabile WezTerm-Version ist von Anfang 2024 (seitdem nur Nightlies), WezTerm braucht mehr Speicher, und es muss zusätzlich installiert und gepflegt werden. WezTerm bleibt optional: `scoop install extras/wezterm`, danach `.\install.ps1 -SkipScoop -SkipMsys2 -SkipDocker`. Dann wird [`config/wezterm/wezterm.lua`](../config/wezterm/wezterm.lua) über `WEZTERM_CONFIG_FILE` aktiviert.

## Wie die Shell gestartet wird

```
env.exe MSYSTEM=UCRT64 CHERE_INVOKING=1 MSYS2_PATH_TYPE=inherit /usr/bin/bash --login
```

| Variable | Wirkung |
|---|---|
| `MSYSTEM=UCRT64` | UCRT64-Umgebung: `/ucrt64/bin` im PATH, Compiler für native Programme |
| `CHERE_INVOKING=1` | bleibt im Startverzeichnis statt `cd ~` |
| `MSYS2_PATH_TYPE=inherit` | übernimmt den Windows-PATH (Scoop, docker.exe, ...). Standard wäre ein minimaler PATH. |

Ladereihenfolge:

```
/etc/profile → ~/.bash_profile → ~/.bashrc
                                  ├─ Block ganz oben: config/bash/bashrc (→ ~/.bashrc.local)
                                  └─ alles darunter: DEINE Einstellungen, die gewinnen
```

Deine Aliase und dein Prompt sind **im Repo** (`config/bash/bashrc`, `config/starship/starship.toml`) und kommen so auf jeden Rechner. Unter den Block in `~/.bashrc` gehört nur, was für diesen einen Rechner gilt; es überschreibt die Repo-Defaults. Setzt du dort `PROMPT_COMMAND` oder `PS1` selbst, ist dieser Prompt aktiv und nicht starship.

## Was `config/bash/bashrc` einrichtet

- History: groß, ohne Duplikate, wird sofort geschrieben (mehrere Tabs teilen sie)
- `EDITOR`/`VISUAL` = nvim, `less` als Pager
- Aliase: `ls`/`grep` mit Farbe, `ll`/`la`/`l`, `lt` (eza-Baum), `..`/`...`, `vim` → nvim, `lg` → lazygit, `open .` → Explorer
- Git-Kürzel (`gs`, `gco`, `gcm`, ...) mit Tab-Completion, siehe [Git-Kürzel](#git-kürzel)
- Angular-CLI-Completion (`ng`): wird erst beim ersten `<Tab>` nach `ng` geladen, weil `ng completion script` Node startet (~1 s)
- Integrationen:
  - **starship**: dein zweizeiliger Prompt (Benutzer, Host, Pfad, Branch, git-Status). Config: [`config/starship/starship.toml`](../config/starship/starship.toml)
  - **zoxide**: `z projektname` springt in häufig benutzte Ordner
  - **fzf**: `Ctrl+R` durchsucht die History, `Ctrl+T` fügt eine Datei ein, `Alt+C` wechselt in einen Ordner
- Docker-Helfer: `docker` (ohne Pfadumschreibung), `docker-engine`, `dwsl` (siehe [05-docker.md](05-docker.md))

### Git-Kürzel

`<Tab>` ergänzt bei allen Kürzeln wie bei `git` selbst (Branches, Remotes, Dateien). Die Git-Completion stammt aus Git for Windows und wird beim ersten `<Tab>` geladen.

| Kürzel | Befehl | | Kürzel | Befehl |
|---|---|---|---|---|
| `g` | `git` | | `gf` | `git fetch --prune` |
| `gs` | `git status -sb` | | `gpl` | `git pull` |
| `ga` | `git add` | | `gp` | `git push` |
| `gaa` | `git add --all` | | `gpf` | `git push --force-with-lease` |
| `gap` | `git add --patch` | | `gpu` | `git push -u origin HEAD` |
| `gc` | `git commit` | | `grb` | `git rebase` |
| `gcm` | `git commit -m` | | `grbi` | `git rebase -i` |
| `gca` | `git commit --amend` | | `grbc` | `git rebase --continue` |
| `gcan` | `git commit --amend --no-edit` | | `grba` | `git rebase --abort` |
| `gco` | `git checkout` | | `gm` | `git merge` |
| `gsw` | `git switch` | | `gcp` | `git cherry-pick` |
| `gswc` | `git switch -c` | | `grs` | `git restore` |
| `gb` | `git branch` | | `grss` | `git restore --staged` |
| `gbd` | `git branch -d` | | `gst` | `git stash` |
| `gd` | `git diff` | | `gstp` | `git stash pop` |
| `gds` | `git diff --staged` | | `gl` | Log als Graph, letzte 20 Commits |

`lg` startet lazygit.

### Optional: Projekt-Sprung `p` (`config/bash/projects.bash`)

Wird nur auf Rechnern geladen, auf denen der Projektordner `$PROJECTS_ROOT` existiert (Standard `/c/configuration-ide`). Auf allen anderen gibt es den Befehl `p` nicht.

| Eingabe | Wirkung |
|---|---|
| `p Miele_LTS14` | springt nach `$PROJECTS_ROOT/Miele_LTS14/git`, ohne `git/` in den Projektordner |
| `p lts14` | ein Namensteil genügt, wenn er nur auf ein Projekt passt |
| `p` / `p miele` | fzf-Auswahl (bei mehreren Treffern vorgefiltert) |
| `p mie<Tab>` | ergänzt Projektnamen |

Anderer Projektordner auf einem Rechner: `PROJECTS_ROOT=/d/projekte` in `~/.bashrc.local`.

Was auf allen Rechnern gelten soll: in `config/bash/bashrc` ändern und committen. Was nur für einen Rechner gilt: unter den Block in `~/.bashrc` oder in `~/.bashrc.local`.

## Pfade zwischen MSYS2 und Windows

| MSYS2 | Windows |
|---|---|
| `/c/Users/me/projekt` | `C:\Users\me\projekt` |
| `~` | `C:\Users\me` (wegen `db_home: env ...` in `nsswitch.conf`) |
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
