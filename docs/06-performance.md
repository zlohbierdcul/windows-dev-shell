# Performance

Unter Windows bremsen vor allem drei Dinge: **Prozessstarts**, **Dateisystemzugriffe** und der **Echtzeitscan des Virenschutzes**. Das Setup berücksichtigt die ersten beiden bereits. Den dritten Punkt kannst du optional angehen.

## Was das Setup schon tut

- Datei-intensive Tools (rg, fd, git, nvim) sind **native Windows-Programme** und keine MSYS2-Ports.
- Die bashrc vermeidet Subshells und externe Aufrufe.
- Der starship-Prompt ist schlank, mit Timeouts.
- Die Shell startet ohne cmd.exe-Wrapper.

Shell-Startzeit messen:

```bash
time bash -i -c exit
```

Werte unter ~300 ms sind gut. Wenn es langsamer ist, kommentierst du nacheinander die `eval`-Zeilen am Ende von `config/bash/bashrc` aus (starship, zoxide, fzf) oder testest ohne bash-completion.

## Dev Drive (empfohlen)

Ein [Dev Drive](https://learn.microsoft.com/windows/dev-drive/) ist ein ReFS-Volume für Quellcode. Defender scannt dort im **Performance-Modus** (asynchron), was git, Builds und Paketmanager spürbar schneller macht. Microsoft nennt bis zu rund 30 %. Dafür ist **kein** Ausschluss im Virenschutz nötig.

Einrichtung (Adminrechte, einmalig):

1. Einstellungen → System → Speicher → Erweiterte Speichereinstellungen → Datenträger & Volumes → **Dev Drive erstellen**
2. Als VHDX (z. B. 100 GB, dynamisch) oder auf einer freien Partition, Laufwerksbuchstabe z. B. `D:`
3. Projekte dorthin verschieben, z. B. `D:\src\...`. In MSYS2 heißt das `/d/src/...`, in der Docker-Distro ebenfalls `/d/src/...`.

Prüfen:

```powershell
fsutil devdrv query D:
```

> Programme mit fest verdrahteten Pfaden (z. B. `C:\configuration-ide\...`) musst du nach dem Umzug neu konfigurieren. Alternativ legst du auf `C:` eine Junction auf den neuen Ort an. Teste das zuerst an einem Projekt.

Caches lassen sich ebenfalls auf das Dev Drive legen (Benutzervariablen):

| Variable | Beispiel |
|---|---|
| `npm_config_cache` | `D:\caches\npm` |
| `GRADLE_USER_HOME` | `D:\caches\gradle` |
| `MAVEN_OPTS` | `-Dmaven.repo.local=D:\caches\m2` |

## Defender-Ausschlüsse (nur nach Rücksprache mit der IT)

Auf Firmenrechnern verwaltet meist die IT den Virenschutz, und Ausschlüsse sind per Richtlinie gesperrt oder unerwünscht. Bevorzuge das Dev Drive. Wenn die IT zustimmt, sind typische Kandidaten:

- `C:\msys64` (Prozess-Ausschluss für `C:\msys64\usr\bin\*.exe` bringt am meisten)
- `%USERPROFILE%\scoop`
- Projektordner

Ausschlüsse senken die Sicherheit: In diesen Ordnern werden Schadprogramme nicht mehr erkannt.

## Große Git-Repos

```bash
git config core.fsmonitor true      # Dateisystem-Monitor von Git for Windows
git config core.untrackedCache true
git config feature.manyFiles true
```

`core.fsmonitor` nutzt den eingebauten Dateisystem-Monitor von Git for Windows. Der MSYS2-git-Port kann das nicht, deshalb verwendet dieses Setup Git for Windows. Falls der Prompt trotzdem langsam ist, schaltest du in `config/starship/starship.toml` das Modul `git_status` ab.
