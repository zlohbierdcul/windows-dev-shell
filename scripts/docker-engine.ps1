<#
.SYNOPSIS
    Starts, stops or shows the Docker Engine running in its WSL2 distro.

.DESCRIPTION
    WSL stops a distro a few seconds after its last process ends, even if dockerd
    is running under systemd. 'start' therefore launches a hidden keep-alive process
    (wsl.exe ... sleep infinity) and waits until dockerd is active.
    'stop' terminates the distro (and with it the keep-alive process).

.EXAMPLE
    .\scripts\docker-engine.ps1 start
.EXAMPLE
    .\scripts\docker-engine.ps1 status
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('start', 'stop', 'restart', 'status')]
    [string]$Action = 'status',

    [string]$Distro = $(if ($env:DEVSHELL_DOCKER_DISTRO) { $env:DEVSHELL_DOCKER_DISTRO } else { 'docker-engine' }),

    [int]$TimeoutSeconds = 90
)

$ErrorActionPreference = 'Stop'
$env:WSL_UTF8 = '1'

function Get-KeepAliveProcess {
    @(Get-CimInstance Win32_Process -Filter "Name = 'wsl.exe'" |
        Where-Object { $_.CommandLine -like "*-d $Distro *" -and $_.CommandLine -like '*sleep infinity*' })
}

function Test-DistroRunning {
    $running = & wsl.exe --list --running --quiet
    if ($LASTEXITCODE -ne 0) { return $false }
    return (@($running | ForEach-Object { ($_ -replace "`0", '').Trim() }) -contains $Distro)
}

function Get-EngineState {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $state = & wsl.exe -d $Distro -u root --exec systemctl is-active docker 2>$null
    $ErrorActionPreference = $previous
    if (-not $state) { return 'unknown' }
    return ([string](@($state)[-1])).Trim()
}

function Start-Engine {
    if ((Get-KeepAliveProcess).Count -eq 0) {
        Start-Process -FilePath 'wsl.exe' -WindowStyle Hidden `
            -ArgumentList @('-d', $Distro, '-u', 'root', '--exec', '/bin/sleep', 'infinity')
    }
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        if ((Get-EngineState) -eq 'active') {
            Write-Host "Docker Engine in WSL distro '$Distro' is running (tcp://127.0.0.1:2376)."
            return
        }
        Start-Sleep -Seconds 2
    }
    throw "dockerd did not become active within $TimeoutSeconds s. Logs: wsl -d $Distro -u root journalctl -u docker -n 50"
}

function Stop-Engine {
    if (Test-DistroRunning) {
        & wsl.exe --terminate $Distro | Out-Host
        Write-Host "WSL distro '$Distro' stopped."
    } else {
        Write-Host "WSL distro '$Distro' is not running."
    }
}

function Show-Status {
    $running = Test-DistroRunning
    $keepAlive = (Get-KeepAliveProcess).Count -gt 0
    $engine = if ($running) { Get-EngineState } else { 'stopped' }
    Write-Host ('{0,-14} {1}' -f 'Distro:', $Distro)
    Write-Host ('{0,-14} {1}' -f 'Running:', $running)
    Write-Host ('{0,-14} {1}' -f 'Keep-alive:', $keepAlive)
    Write-Host ('{0,-14} {1}' -f 'dockerd:', $engine)
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        $previous = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $context = & docker context show 2>$null
        $ErrorActionPreference = $previous
        Write-Host ('{0,-14} {1}' -f 'docker context:', $context)
    }
}

switch ($Action) {
    'start' { Start-Engine }
    'stop' { Stop-Engine }
    'restart' { Stop-Engine; Start-Engine }
    'status' { Show-Status }
}
