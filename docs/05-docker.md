# Docker

## Aufbau

| Teil | Wo | Herkunft |
|---|---|---|
| `docker.exe`, `docker compose`, `docker buildx` | Windows, nativ | Scoop (`docker`, `docker-compose`, `docker-buildx`) |
| `lazydocker` (Oberfläche im Terminal) | Windows, nativ | Scoop (`lazydocker`) |
| `docker-credential-wincred` (`docker login` → Windows-Anmeldeinformationsverwaltung) | Windows, nativ | Scoop-Manifest im Repo: `packages/scoop-manifests/` |
| `dockerd`, `containerd` | WSL2-Distro `docker-engine` (Ubuntu 24.04), gestartet von systemd | apt-Repo von download.docker.com |
| Verbindung | `tcp://127.0.0.1:2376`, gegenseitiges TLS | docker context `wsl-engine` |
| Client-Zertifikate | `~\.docker\wsl-engine\{ca,cert,key}.pem` | erzeugt in der Distro unter `/etc/docker/certs` |

Lizenz: Docker Engine, CLI, Compose und Buildx sind Open Source (Apache 2.0). Docker Desktop wird **nicht** verwendet.

### Warum eine eigene Distro?

- Sie ist unabhängig von deiner normalen Ubuntu-Distro: Diese bleibt unberührt und kann ohne Docker neu aufgesetzt werden.
- Die Einstellungen sind speziell auf Docker zugeschnitten:
  - `systemd = true`
  - Laufwerke unter `/c`, `/d` statt `/mnt/c`
  - Windows-PATH wird nicht angehängt
  - root ist Standardbenutzer
- Images, Container und Volumes liegen im ext4-Dateisystem der Distro (VHDX) und sind dadurch schnell.

### Warum TLS?

Ein Docker-Daemon ohne Authentifizierung auf einem TCP-Port gibt **jedem** lokalen Prozess root-Rechte in der VM. Sogar Webseiten können ihn per DNS-Rebinding erreichen. Mit `tlsverify` nimmt der Daemon nur Verbindungen mit dem Client-Zertifikat an, und das liegt in deinem Benutzerprofil.

## Benutzung

```bash
docker version                 # Client (Windows) + Server (WSL)
docker run --rm hello-world
docker compose up -d
```

Das funktioniert genauso aus PowerShell, Neovim oder einer IDE, denn der aktive docker context gilt global.

### Engine starten und stoppen

WSL beendet eine Distro wenige Sekunden nach dem letzten Prozess, auch wenn dockerd noch läuft. Deshalb hält ein unsichtbarer Prozess (`wsl.exe -d docker-engine ... sleep infinity`) sie am Leben. Er wird bei der Anmeldung über eine Verknüpfung im Autostart-Ordner gestartet (abschaltbar mit `-NoDockerAutostart`).

```bash
docker-engine status
docker-engine start
docker-engine stop       # beendet die Distro, Container stoppen
docker-engine restart
```

In PowerShell: `.\scripts\docker-engine.ps1 start`

### Bind-Mounts (Ordner in den Container einhängen)

Der Daemon läuft unter Linux und kennt nur Linux-Pfade. Die Distro hängt `C:` unter `/c` ein, also unter demselben Pfad wie MSYS2:

```bash
# MSYS2-Shell: einfach $(pwd) verwenden
docker run --rm -v "$(pwd):/app" -w /app node:22 npm test
```

Dafür sorgt die Funktion `docker` in der bashrc: Sie schaltet die MSYS2-Pfadumschreibung für docker-Aufrufe ab, sodass `/c/...` unverändert beim Daemon ankommt.

**docker compose** (nativ) bekommt `COMPOSE_CONVERT_WINDOWS_PATHS=1`. Compose schreibt damit `C:\projekt\src` in Volume-Definitionen zu `/c/projekt/src` um, und relative Pfade wie `./src:/app` funktionieren.

**PowerShell:** Hier gibst du den Pfad im Linux-Format an:
```powershell
docker run --rm -v /c/Users/me/projekt:/app alpine ls /app
```

**Absolute Pfade als Dateiargumente** (z. B. `docker build -f /c/x/Dockerfile`) funktionieren in MSYS2 wegen der abgeschalteten Umschreibung **nicht**. docker.exe ist ein Windows-Programm und kennt `/c/x` nicht. Nimm relative Pfade oder `-f "$(cygpath -w /c/x/Dockerfile)"`.

### Performance von Bind-Mounts

Bind-Mounts aus `C:` laufen über das WSL-Dateisystem-Protokoll und sind **deutlich langsamer** als ein natives Linux-Dateisystem. Für Quellcode, der gelesen wird, ist das meist in Ordnung. Für Verzeichnisse mit vielen Schreibzugriffen (`node_modules`, Build-Caches, Datenbanken) nimmst du **Named Volumes**:

```yaml
services:
  app:
    volumes:
      - ./:/app              # Code aus Windows
      - node_modules:/app/node_modules   # schnell, liegt in der Distro
volumes:
  node_modules:
```

### Befehle direkt in der Distro: `dwsl`

`dwsl` führt einen Befehl in der Docker-Distro im aktuellen Verzeichnis aus. Das ist nützlich für Linux-Werkzeuge oder um Pfadprobleme auszuschließen:

```bash
dwsl docker compose up        # compose komplett in Linux
dwsl bash                     # Shell in der Distro
```

### Ports

Veröffentlichte Ports (`-p 8080:80`) sind unter Windows als `localhost:8080` erreichbar. Das übernimmt die localhost-Weiterleitung von WSL.

### Überblick: lazydocker

Statt der Oberfläche von Docker Desktop: `lazydocker` im Terminal (im Stil von lazygit). Es zeigt Container, Compose-Projekte, Images und Volumes mit Logs, CPU/RAM und Konfiguration, und startet, stoppt, löscht oder öffnet eine Shell im Container per Taste (`?` zeigt alle Tasten).

- Start mit `lazydocker` oder kurz `lzd` aus der MSYS2-Shell. Läuft die Engine nicht: `docker-engine start`.
- lazydocker übernimmt aus dem docker context nur die Adresse, nicht die TLS-Zertifikate (Fehler *"Client sent an HTTP request to an HTTPS server"*). Die bashrc startet es deshalb über eine Funktion, die nur für lazydocker `DOCKER_HOST`, `DOCKER_TLS_VERIFY` und `DOCKER_CERT_PATH` setzt; `docker.exe` nutzt weiter den context. Aus PowerShell: `$env:DOCKER_HOST='tcp://127.0.0.1:2376'; $env:DOCKER_TLS_VERIFY='1'; $env:DOCKER_CERT_PATH="$HOME\.docker\wsl-engine"; lazydocker`.
- In einem Ordner mit Compose-Datei gestartet, zeigt es dieses Compose-Projekt zuerst.
- Compose-Aktionen laufen über `docker compose`, mit demselben Projektnamen wie auf der Kommandozeile.

## Ressourcen

Die WSL2-VM teilt sich alle Distros. Speicher und CPU begrenzt du global in `%USERPROFILE%\.wslconfig`:

```ini
[wsl2]
memory=8GB
processors=4
```

Danach `wsl --shutdown`.

Alternative zum Keep-alive-Prozess: `.wslconfig` → `[general]` → `instanceIdleTimeout=-1`. Das hält dann aber **alle** Distros dauerhaft am Leben.

## Wartung

| Aufgabe | Befehl |
|---|---|
| Engine aktualisieren | `.\update.ps1` (apt upgrade in der Distro) |
| CLI aktualisieren | `scoop update docker docker-compose docker-buildx` |
| Speicher aufräumen | `docker system prune` (mit `-a --volumes` gründlich) |
| Logs des Daemons | `wsl -d docker-engine journalctl -u docker -n 100` |
| Distro komplett neu | `.\uninstall.ps1 -RemoveDockerDistro`, dann `.\install.ps1 -SkipScoop -SkipMsys2 -SkipConfig` |

`daemon.json` setzt `"log-driver": "local"`. Container-Logs werden damit komprimiert und rotiert, statt unbegrenzt zu wachsen.

## Windows-Container?

Werden hier nicht unterstützt. Das Scoop-Paket `docker` enthält zwar `dockerd.exe` für Windows-Container, das Setup nutzt es aber nicht.
