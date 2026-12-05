<#
.SYNOPSIS
    Upgrades everything installed by install.ps1: Scoop apps, MSYS2 packages and
    the packages in the Docker WSL distro.

.DESCRIPTION
    Configuration changes from the repository are picked up by 'git pull' alone
    (the profile only links into the repo). New entries in packages\*.txt need
    another run of install.ps1.
#>
[CmdletBinding()]
param(
    [string]$Msys2Root = $(if ($env:DEVSHELL_MSYS2_ROOT) { $env:DEVSHELL_MSYS2_ROOT } else { 'C:\msys64' }),
    [string]$DockerDistro = $(if ($env:DEVSHELL_DOCKER_DISTRO) { $env:DEVSHELL_DOCKER_DISTRO } else { 'docker-engine' }),
    [switch]$SkipScoop,
    [switch]$SkipMsys2,
    [switch]$SkipDocker
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot

. (Join-Path $RepoRoot 'scripts\lib.ps1')
$RepoRoot = Get-LongPath $RepoRoot
. (Join-Path $RepoRoot 'scripts\scoop.ps1')
. (Join-Path $RepoRoot 'scripts\msys2.ps1')
. (Join-Path $RepoRoot 'scripts\docker.ps1')

Assert-NotAdmin
Assert-NotPackaged

if (-not $SkipScoop) {
    Invoke-Step 'Scoop apps' {
        Add-PathEntry (Join-Path (Get-ScoopRoot) 'shims')
        scoop update | Out-Host
        scoop update '*' | Out-Host
        scoop cleanup '*' | Out-Host
    }
}

if (-not $SkipMsys2) {
    Invoke-Step 'MSYS2 packages' {
        Invoke-Msys2 -Root $Msys2Root -Command 'pacman -Syuu --noconfirm' -AllowFailure
        Invoke-Msys2 -Root $Msys2Root -Command 'pacman -Syuu --noconfirm'
    }
}

if (-not $SkipDocker) {
    Invoke-Step "Docker distro '$DockerDistro'" {
        if ((Get-WslDistroNames) -notcontains $DockerDistro) {
            Write-Note "WSL distro '$DockerDistro' not found, skipping"
            return
        }
        Invoke-InDistro $DockerDistro @('bash', '-c', 'export DEBIAN_FRONTEND=noninteractive; apt-get update -q && apt-get upgrade -y -q')
    }
}

if (-not (Write-StepSummary)) { exit 1 }
