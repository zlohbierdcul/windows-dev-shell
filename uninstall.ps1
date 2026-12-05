<#
.SYNOPSIS
    Removes the configuration made by install.ps1.

.DESCRIPTION
    Removes: managed blocks in ~/.bashrc and ~/.bash_profile, the Neovim junction
    (only if it points into this repo), user environment variables, the Windows
    Terminal fragment, the Docker autostart shortcut and the docker context.

    Not removed (see docs/02-installation.md, section "Deinstallation"):
    Scoop and its apps, MSYS2, 'db_home: windows' in nsswitch.conf, backups (*.bak-*).

    -RemoveDockerDistro additionally deletes the Docker WSL distro INCLUDING all
    images, containers and volumes, plus the client certificates.
#>
[CmdletBinding()]
param(
    [string]$DockerDistro = $(if ($env:DEVSHELL_DOCKER_DISTRO) { $env:DEVSHELL_DOCKER_DISTRO } else { 'docker-engine' }),
    [switch]$RemoveDockerDistro
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot

. (Join-Path $RepoRoot 'scripts\lib.ps1')
$RepoRoot = Get-LongPath $RepoRoot
. (Join-Path $RepoRoot 'scripts\configs.ps1')
. (Join-Path $RepoRoot 'scripts\docker.ps1')
Assert-NotPackaged

Invoke-Step 'Bash config' {
    Remove-ManagedBlock (Join-Path $HOME '.bashrc')
    Remove-ManagedBlock (Join-Path $HOME '.bash_profile')
}

Invoke-Step 'Neovim config link' {
    $target = Join-Path $env:LOCALAPPDATA 'nvim'
    if (Test-JunctionTo -Path $target -Target (Join-Path $RepoRoot 'config\nvim')) {
        # DirectoryInfo.Delete() without recursion removes only the junction, not the repo files.
        (Get-Item -LiteralPath $target -Force).Delete()
        Write-Note "Removed junction $target"
    } else {
        Write-Note "$target is not a junction into this repo, left untouched"
    }
}

Invoke-Step 'Terminal config and environment variables' {
    $fragmentDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\windows-dev-shell'
    if (Test-Path -LiteralPath $fragmentDir) {
        Remove-Item -LiteralPath $fragmentDir -Recurse
        Write-Note "Removed $fragmentDir"
    }
    foreach ($name in 'WEZTERM_CONFIG_FILE', 'DEVSHELL_MSYS2_ROOT', 'DEVSHELL_DOCKER_DISTRO', 'COMPOSE_CONVERT_WINDOWS_PATHS') {
        Remove-UserEnv $name
    }
}

Invoke-Step 'Docker context and autostart' {
    Remove-DockerAutostart
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        $contexts = @(& docker context ls --format '{{.Name}}')
        if ($contexts -contains $script:DockerContextName) {
            Invoke-Native docker @('context', 'use', 'default')
            Invoke-Native docker @('context', 'rm', $script:DockerContextName)
        }
    }
}

if ($RemoveDockerDistro) {
    Invoke-Step "Docker WSL distro '$DockerDistro' (incl. all images and volumes)" {
        if ((Get-WslDistroNames) -contains $DockerDistro) {
            Invoke-Native wsl.exe @('--unregister', $DockerDistro)
        }
        $certDir = Get-DockerCertDir
        if (Test-Path -LiteralPath $certDir) {
            Remove-Item -LiteralPath $certDir -Recurse
            Write-Note "Removed $certDir"
        }
    }
}

if (-not (Write-StepSummary)) { exit 1 }
