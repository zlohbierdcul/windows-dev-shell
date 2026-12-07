# Neovim – Spickzettel

`<leader>` = **Leertaste**. Leertaste drücken und kurz warten → which-key zeigt alle Befehle.
Config öffnen: `<leader>fc`  ·  Diese Datei: `~/AppData/Local/nvim/CHEATSHEET.md`

## VSCode → Neovim

| VSCode | Neovim | Funktion |
|---|---|---|
| Ctrl+B | `Ctrl+B` oder `<leader>e` | Explorer (Ordnerbaum) |
| Ctrl+P | `Ctrl+P` oder `<leader><leader>` | Datei öffnen |
| Ctrl+Shift+F | `<leader>/` | Im Projekt suchen |
| Ctrl+Shift+P | `<leader>sc` | Befehlspalette |
| Ctrl+S | `Ctrl+S` | Speichern |
| Ctrl+/ | `Ctrl+/` | Kommentieren |
| Ctrl+` | `Ctrl+\` | Terminal ein/aus (`Esc Esc` = raus aus Eingabe) |
| F12 | `gd` / `F12` | Gehe zu Definition |
| Alt+← / Alt+→ | `Ctrl+O` / `Ctrl+I` (oder `Alt+←` / `Alt+→`) | Zurück / vorwärts springen |
| Shift+F12 | `gr` / `Shift+F12` | Referenzen |
| F2 | `F2` / `<leader>cr` | Umbenennen |
| Ctrl+. | `<leader>ca` | Quick Fix / Code-Aktion |
| Hover | `K` | Doku/Typ anzeigen |
| Shift+Alt+F | `<leader>cf` | Formatieren |
| Problems-Panel | `<leader>xx` | Alle Fehler |
| Outline | `<leader>xs` | Symbole der Datei |
| Alt+↑/↓ | `Alt+↑/↓` | Zeile verschieben |
| Tabs wechseln | `Shift+H` / `Shift+L` | Vorheriger / nächster Tab |
| Tab schließen | `<leader>bd` | Buffer schließen |
| Source Control | `<leader>gg` | Lazygit |
| Diff / Compare | `<leader>gd` / `<leader>gD` | Änderungen anzeigen / Branches oder Commits vergleichen |

## Autovervollständigung
Tippen → Popup erscheint. `Tab`/`Enter` übernehmen, Pfeile oder `Ctrl+N/P` wählen,
`Ctrl+Space` manuell öffnen, `Esc` schließen.

## Explorer (Neo-tree)
`a` neu (mit `/` am Ende = Ordner) · `r` umbenennen · `d` löschen · `c` kopieren · `m` verschieben
`H` versteckte Dateien · `Enter`/`l` öffnen · `h` zuklappen · `?` Hilfe · Reiter oben: Dateien/Buffer/Git

## Colortheme
- Wählen: `<leader>ft` (Live-Vorschau, Auswahl wird gespeichert)
- Neues installieren: in `lua/plugins/colorschemes.lua` eine Zeile ergänzen, z. B.
  `{ "github-user/theme-name.nvim", lazy = false, priority = 1000 },` (GitHub-Pfad des Themes) → Neovim neu starten
- Themes finden: https://dotfyle.com/neovim/colorscheme/top

## Neue Sprache
- Language Server: `:Mason` → Server suchen → `i` (wird danach automatisch aktiv)
- Syntax-Highlighting: installiert sich beim Öffnen einer Datei automatisch

## Markdown
`<leader>um` formatierte Darstellung im Editor an/aus (Cursorzeile zeigt Rohtext) · `<leader>mp` Live-Vorschau im Browser (mit Bildern und Mermaid)

## Git
`]h` / `[h` nächste/vorherige Änderung · `<leader>hp` Vorschau · `<leader>hr` verwerfen
`<leader>hs` stagen · `<leader>hb` Blame · `<leader>hB` Inline-Blame (GitLens) · `<leader>gs` Status

Diff-Ansicht: `<leader>gd` aktuelle Änderungen · `<leader>gD` zwei Branches/Commits/Tags auswählen (erst ALT, dann NEU) · `<leader>gh` Verlauf der Datei · `<leader>gH` Verlauf des Branches · in der Ansicht `Tab`/`Shift+Tab` nächste Datei, `q` schließen

## Debugger (wie VSCode)
`F9` Breakpoint · `F5` Start/Weiter · `F10` Step Over · `F11` Step Into · `Shift+F11` Step Out · `Shift+F5` Stopp
`<leader>du` Debug-Oberfläche · `<leader>de` Ausdruck auswerten · `<leader>dB` bedingter Breakpoint
Vorkonfiguriert: Python, JavaScript/TypeScript/Node. `.vscode/launch.json` wird gelesen.

## Schneller bewegen & editieren
- **Flash:** `s` + 1–2 Zeichen → angezeigten Buchstaben tippen = Sprung. `S` = Code-Block markieren
- **Textobjekte:** `vif` Funktionsinhalt markieren · `daf` Funktion löschen · `cia` Argument ändern · `vic` Klasse
- **Surround:** `gsaiw"` Wort in "" · `gsd"` "" entfernen · `gsr"'` "" → ''

## Sessions
Offene Dateien werden pro Ordner gespeichert. Startseite → `s` oder `<leader>qs` stellt sie wieder her.

## Umschalter
`<leader>uf` Format beim Speichern (Standard AUS) · `<leader>uw` Zeilenumbruch
`<leader>ur` relative Zeilennummern · `<leader>uh` Inlay Hints

## Vim-Grundlagen (die wichtigsten)
`i` Einfügen · `Esc` zurück · `v` markieren · `y` kopieren · `p` einfügen · `u` undo · `Ctrl+R` redo
`dd` Zeile löschen · `yy` Zeile kopieren · `/text` suchen, `n` nächster Treffer · `:w` speichern · `:q` schließen
Interaktiver Kurs: `:Tutor`

## Wartung
`<leader>l` Plugins (Lazy: `U` = Update) · `<leader>cm` Mason · `:checkhealth` Diagnose
