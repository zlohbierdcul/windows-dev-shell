# ============================================================================
# Richtet alles ein, was diese Neovim-Konfiguration braucht (Windows, winget).
# Aufruf nach dem Klonen:   & "$env:LOCALAPPDATA\nvim\install.ps1"
# Bereits installierte Programme werden übersprungen. Danach Terminal neu öffnen.
# ============================================================================
$ErrorActionPreference = 'Stop'

function Install-IfMissing([string]$Command, [string]$WingetId, [string]$Name) {
    if (Get-Command $Command -ErrorAction SilentlyContinue) {
        Write-Host "  ok        $Name" -ForegroundColor DarkGray
        return
    }
    Write-Host "  install   $Name ($WingetId)" -ForegroundColor Cyan
    winget install --id $WingetId -e --accept-source-agreements --accept-package-agreements --silent
}

Write-Host "Programme:" -ForegroundColor Yellow
Install-IfMissing nvim       Neovim.Neovim              'Neovim'
Install-IfMissing git        Git.Git                    'Git (inkl. Git Bash)'
Install-IfMissing node       OpenJS.NodeJS.LTS          'Node.js (Language Server, JS-Debugger)'
Install-IfMissing rg         BurntSushi.ripgrep.MSVC    'ripgrep (Projektsuche)'
Install-IfMissing fd         sharkdp.fd                 'fd (Dateisuche)'
Install-IfMissing lazygit    JesseDuffield.lazygit      'lazygit'
Install-IfMissing py         Python.Python.3.13        'Python (Python-Debugger)'
Install-IfMissing java       EclipseAdoptium.Temurin.21.JDK 'Java 21 (Java Language Server)'

# C-Compiler für die Treesitter-Parser (Syntax-Highlighting).
# Visual Studio Build Tools (cl.exe) gehen auch; zig ist der schlanke Weg.
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$hasMsvc = (Test-Path $vswhere) -and (& $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
if (-not $hasMsvc) { Install-IfMissing zig zig.zig 'zig (C-Compiler für Treesitter)' }
else { Write-Host "  ok        C-Compiler (Visual Studio Build Tools)" -ForegroundColor DarkGray }

# Schrift mit Icons (Nerd Font)
$fonts = @("$env:WINDIR\Fonts", "$env:LOCALAPPDATA\Microsoft\Windows\Fonts")
if (-not (Get-ChildItem $fonts -Filter '*Nerd*' -ErrorAction SilentlyContinue)) {
    Write-Host "  install   JetBrainsMono Nerd Font" -ForegroundColor Cyan
    winget install --id DEVCOM.JetBrainsMonoNerdFont -e --accept-source-agreements --accept-package-agreements --silent
} else { Write-Host "  ok        Nerd Font" -ForegroundColor DarkGray }

# PATH dieser Sitzung auffrischen, damit frisch installierte Programme gefunden werden
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

Write-Host "Treesitter-CLI:" -ForegroundColor Yellow
if (Get-Command tree-sitter -ErrorAction SilentlyContinue) { Write-Host "  ok        tree-sitter" -ForegroundColor DarkGray }
elseif (Get-Command npm -ErrorAction SilentlyContinue) { npm install -g tree-sitter-cli }
else { Write-Warning "npm nicht gefunden - Terminal neu öffnen und Skript erneut starten." }

Write-Host "Plugins (exakt die Versionen aus lazy-lock.json):" -ForegroundColor Yellow
if (Get-Command nvim -ErrorAction SilentlyContinue) {
    nvim --headless "+Lazy! restore" +qa
    Write-Host "  fertig"
} else { Write-Warning "nvim nicht gefunden - Terminal neu öffnen und Skript erneut starten." }

Write-Host ""
Write-Host "Fertig. Jetzt noch:" -ForegroundColor Green
Write-Host "  1. Im Terminal (z. B. Windows Terminal) als Schrift eine 'Nerd Font' einstellen."
Write-Host "  2. nvim starten - Language Server, Formatter und Debugger installieren sich beim"
Write-Host "     ersten Start automatisch (Fortschritt mit :Mason, dauert ein paar Minuten)."
