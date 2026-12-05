# Troubleshooting

## Installation

**"running scripts is disabled on this system"**
Execution Policy setzen: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`. Falls eine Richtlinie das verhindert: `powershell -ExecutionPolicy Bypass -File .\install.ps1`.

**"Please run this script from a normal (non-elevated) PowerShell"**
Scoop installiert pro Benutzer und verweigert Adminrechte. Starte eine normale PowerShell.

**Ein Schritt schlägt fehl**
Die übrigen Schritte laufen trotzdem weiter. Am Ende steht eine Zusammenfassung. Behebe den Fehler und führe `.\install.ps1` erneut aus. Mit `-Skip*` kannst du fertige Schritte überspringen.

**Scoop: "Von der Übertragungsverbindung können keine Daten gelesen werden" / "URL ... is not valid"**
Der Download von GitHub ist abgebrochen, meist wegen Proxy oder Virenscanner. Das Skript versucht es bis zu dreimal und räumt halbe Installationen auf. Bleibt der Fehler, installierst du das Paket später einzeln nach: `scoop uninstall <app>; scoop install <app>`.

**"Neovim is running" / "Der Prozess kann nicht auf die Datei zugreifen"**
Eine vorhandene Neovim-Config ohne Git wird vor dem Verlinken ins Backup verschoben. Das geht nur, wenn kein Programm Dateien darin geöffnet hat. Schließe alle Neovim-Fenster und alle Terminals, Explorer-Fenster oder Claude-Code-Sitzungen, die in `%LOCALAPPDATA%\nvim` arbeiten, und führe das Skript erneut aus. Eine Config, die als eigenes Git-Repo vorliegt, wird nur mit `-ReplaceNvimConfig` verschoben.

**"This PowerShell was started from the packaged app ..."**
Das Skript läuft in einem Terminal, das zu einer Store-/MSIX-App gehört (z. B. das Terminal in der Claude-App). Solche Apps leiten Änderungen unter `%LOCALAPPDATA%` in ihren privaten Ordner `%LOCALAPPDATA%\Packages\<App>\LocalCache\Local` um. Die Neovim-Junction wäre dann nur innerhalb dieser App sichtbar, und nvim in Windows Terminal würde ohne Config starten. Starte das Skript aus Windows Terminal oder einer PowerShell aus dem Startmenü.

**nvim startet ohne Config, obwohl `install.ps1` "Linked ..." gemeldet hat**
Wahrscheinlich lief das Skript (vor dem Schutz oben) in einer App-Umgebung. Prüfen: `Get-ChildItem $env:LOCALAPPDATA\Packages\*\LocalCache\Local\nvim*`. Ein dort liegendes `nvim.bak-*` mit `Move-Item` aus Windows Terminal nach `%LOCALAPPDATA%` zurückholen, dann `.\install.ps1 -SkipScoop -SkipMsys2 -SkipDocker` aus Windows Terminal erneut ausführen.

**Firmen-Proxy**
Für PowerShell/Scoop: `scoop config proxy proxy.firma.de:8080`. Für MSYS2: `export http_proxy=... https_proxy=...` in `~/.bashrc.local`. Für apt in der Docker-Distro: `/etc/apt/apt.conf.d/proxy.conf`. Für dockerd (Image-Pulls): ein systemd-Drop-in mit `Environment=HTTPS_PROXY=...`.

## Shell

**Die Config wird nicht geladen (kein starship-Prompt)**
- `cat ~/.bashrc`: Ist der Block `# >>> windows-dev-shell >>>` vorhanden?
- `cat ~/.bash_profile`: Lädt die Datei `~/.bashrc`?
- `echo $HOME` sollte `/c/Users/<name>` zeigen. Falls `/home/<name>`: In `C:\msys64\etc\nsswitch.conf` muss `db_home: env windows cygwin desc` stehen. `db_home: windows` allein genügt bei Domänenkonten nicht. Danach alle MSYS2-Fenster schließen, denn die Einstellung wird nur beim Start des ersten MSYS2-Prozesses gelesen.
- In Git Bash geht alles, in MSYS2 nicht: Das ist fast immer das HOME-Problem oben. Git Bash nutzt diese Einstellung von Haus aus.

**`$'\r': command not found`**
Die Datei hat CRLF-Zeilenenden. Das Repo erzwingt LF per `.gitattributes`. Falls das Repo vorher mit `core.autocrlf=true` ausgecheckt war: `git rm --cached -r . && git reset --hard`.

**Scoop-Tools werden nicht gefunden**
Die Shell muss mit `MSYS2_PATH_TYPE=inherit` gestartet werden (Windows-Terminal-Profil "MSYS2 UCRT64"). Prüfen mit `echo $PATH | tr ':' '\n' | grep scoop`.

**Falsches `find`/`sort` (Windows-Version)**
Das passiert, wenn `/usr/bin` nicht vorne im PATH steht. Prüfen mit `type -a find`.

**Umlaute/Zeichen kaputt in nativen Programmen**
In `~/.bashrc.local`: `export LANG=de_DE.UTF-8`. Für Windows-weites UTF-8: Region → Administrative Einstellungen → "Beta: Unicode UTF-8 für weltweite Sprachunterstützung".

## Docker

**`docker version` zeigt keinen Server / "error during connect"**
1. `docker-engine status`: Läuft die Distro? Läuft dockerd?
2. `docker-engine start`
3. `docker context show` sollte `wsl-engine` ausgeben, sonst `docker context use wsl-engine`.
4. Daemon-Logs: `wsl -d docker-engine journalctl -u docker -n 50`

**`error getting credentials - err: exec: "docker-credential-wincred": executable file not found`**
In `~/.docker/config.json` steht `"credsStore": "wincred"` (oft ein Rest von Docker Desktop oder Rancher Desktop). docker.exe fragt dann bei jedem Pull diesen Helfer nach Zugangsdaten. `install.ps1` installiert ihn über `packages/scoop-manifests/docker-credential-wincred.json`; einzeln nachinstallieren: `scoop install $HOME\windows-dev-shell\packages\scoop-manifests\docker-credential-wincred.json`, danach ein neues Terminal öffnen. `docker login` speichert Zugangsdaten damit in der Windows-Anmeldeinformationsverwaltung statt im Klartext in `config.json`.

**lazydocker: "Client sent an HTTP request to an HTTPS server"**
lazydocker übernimmt aus dem docker context keine TLS-Zertifikate. Aus der MSYS2-Shell über `lazydocker`/`lzd` starten (die bashrc-Funktion setzt die Variablen), siehe [05-docker.md](05-docker.md#überblick-lazydocker).

**`wsl --install ... --name` unbekannt**
WSL ist zu alt. `wsl --update` ausführen, danach `.\install.ps1 -SkipScoop -SkipMsys2 -SkipConfig`.

**systemd läuft nicht in der Distro**
`wsl -d docker-engine cat /etc/wsl.conf` muss `systemd = true` enthalten. Dann `wsl --terminate docker-engine` und erneut starten.

**TLS-Fehler ("certificate signed by unknown authority", "bad certificate")**
Die Zertifikate passen nicht mehr zusammen, z. B. nach einer neu erzeugten Distro. Dann neu ausrollen:
```powershell
wsl -d docker-engine -u root rm -rf /etc/docker/certs
.\install.ps1 -SkipScoop -SkipMsys2 -SkipConfig
```

**Bind-Mount ist leer im Container**
Der Pfad kam als Windows-Pfad oder falsch umgeschrieben an. In MSYS2: `docker run -v "$(pwd):/app" ...` (die docker-Funktion aus der bashrc muss aktiv sein: `type docker`). In PowerShell: `/c/...`-Pfade verwenden. Kontrolle: `dwsl ls /c/Users`.

**Ports nicht erreichbar**
Prüfe in `%USERPROFILE%\.wslconfig`, ob `localhostForwarding=false` gesetzt ist. Bei `networkingMode=mirrored` funktioniert localhost ebenfalls.

**Distro stoppt nach kurzer Zeit**
Der Keep-alive-Prozess fehlt. `docker-engine start` startet ihn. Für den Autostart prüfst du, ob `shell:startup` die Verknüpfung "windows-dev-shell docker engine" enthält.
