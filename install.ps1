<#
.SYNOPSIS
    Installs the windows-dev-shell environment.

.DESCRIPTION
    1. Scoop + native CLI tools (packages\scoop.txt): neovim, ripgrep, fd, fzf, docker CLI, ...
    2. MSYS2 (UCRT64) + packages (packages\msys2.txt), HOME = Windows profile
    3. Shared config: bash, Neovim, Windows Terminal profile as default (config\)
    4. Docker Engine in a dedicated WSL2 distro, reachable by the native docker.exe

    Idempotent: run it again after 'git pull' or on a new machine.
    Run from a normal (non-elevated) PowerShell. See README.md and docs\.

.EXAMPLE
    .\install.ps1
.EXAMPLE
    .\install.ps1 -SkipDocker
.EXAMPLE
    .\install.ps1 -NvimConfigRepo https://github.com/me/nvim-config.git
#>
[CmdletBinding()]
param(
    # MSYS2 install location. Only the default is installed automatically.
    [string]$Msys2Root = 'C:\msys64',

    # Name of the dedicated WSL distro that runs dockerd.
    [string]$DockerDistro = 'docker-engine',

    # WSL distribution the Docker distro is created from (see: wsl --list --online).
    [string]$DockerBaseDistro = 'Ubuntu-24.04',

    # Clone this git repo as Neovim config instead of linking config\nvim.
    [string]$NvimConfigRepo,

    # Replace an existing, separately git-managed Neovim config (kept as backup).
    [switch]$ReplaceNvimConfig,

    [switch]$SkipScoop,
    [switch]$SkipMsys2,
    [switch]$SkipConfig,
    [switch]$SkipDocker,

    # Do not start the Docker engine automatically at logon.
    [switch]$NoDockerAutostart
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot

. (Join-Path $RepoRoot 'scripts\lib.ps1')
$RepoRoot = Get-LongPath $RepoRoot
. (Join-Path $RepoRoot 'scripts\scoop.ps1')
. (Join-Path $RepoRoot 'scripts\msys2.ps1')
. (Join-Path $RepoRoot 'scripts\configs.ps1')
. (Join-Path $RepoRoot 'scripts\docker.ps1')

Assert-NotAdmin
Assert-NotPackaged
Write-Host "windows-dev-shell installer - repo: $RepoRoot" -ForegroundColor Cyan

if (-not $SkipScoop) {
    Invoke-Step 'Scoop and CLI tools' {
        Install-ScoopPackages -ListFile (Join-Path $RepoRoot 'packages\scoop.txt')
    }
}

if (-not $SkipMsys2) {
    Invoke-Step 'MSYS2 (UCRT64)' {
        Install-Msys2 -Root $Msys2Root -ListFile (Join-Path $RepoRoot 'packages\msys2.txt')
    }
}

if (-not $SkipConfig) {
    Invoke-Step 'Shell, editor and terminal config' {
        Install-DevShellConfig -RepoRoot $RepoRoot -Msys2Root $Msys2Root -DockerDistro $DockerDistro `
            -NvimConfigRepo $NvimConfigRepo -ReplaceNvimConfig:$ReplaceNvimConfig
    }
}

if (-not $SkipDocker) {
    Invoke-Step 'Docker Engine (WSL2) and native CLI' {
        Install-DockerEngine -RepoRoot $RepoRoot -Distro $DockerDistro -BaseDistro $DockerBaseDistro -Autostart (-not $NoDockerAutostart)
    }
}

$allOk = Write-StepSummary

Write-Host ''
Write-Host 'Next steps:' -ForegroundColor Cyan
Write-Host '  1. Close all terminals so the new environment variables apply.'
Write-Host '  2. Open Windows Terminal - "MSYS2 UCRT64" is the default profile.'
Write-Host '  3. Check: docker version ; nvim --version ; echo $MSYSTEM'
Write-Host '  Details and troubleshooting: docs\'

if (-not $allOk) { exit 1 }
