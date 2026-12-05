# Docker Engine in a dedicated WSL2 distro + native docker.exe on Windows.
# Dot-source after lib.ps1. See docs/05-docker.md for the design.

$script:DockerContextName = 'wsl-engine'

function Test-WslAvailable {
    if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { return $false }
    $env:WSL_UTF8 = '1'
    & wsl.exe --status | Out-Null
    return ($LASTEXITCODE -eq 0)
}

function Get-WslDistroNames {
    $env:WSL_UTF8 = '1'
    $output = & wsl.exe --list --quiet
    if ($LASTEXITCODE -ne 0) { return @() }
    return @($output | ForEach-Object { ($_ -replace "`0", '').Trim() } | Where-Object { $_ })
}

# Runs a program inside the distro as root and throws on failure.
function Invoke-InDistro([string]$Distro, [string[]]$Command) {
    Invoke-Native wsl.exe (@('-d', $Distro, '-u', 'root', '--exec') + $Command)
}

# Windows path -> path inside the distro (depends on the automount root, so ask wslpath).
function Get-DistroPath([string]$Distro, [string]$WindowsPath) {
    $output = & wsl.exe -d $Distro -u root --exec wslpath -a -u $WindowsPath
    if ($LASTEXITCODE -ne 0 -or -not $output) { throw "wslpath failed for $WindowsPath" }
    return (@($output)[-1]).Trim()
}

function Get-DockerCertDir {
    Join-Path $env:USERPROFILE ".docker\$script:DockerContextName"
}

function Set-DockerContext([string]$CertDir) {
    $name = $script:DockerContextName
    $spec = "host=tcp://127.0.0.1:2376,ca=$CertDir\ca.pem,cert=$CertDir\cert.pem,key=$CertDir\key.pem"
    $existing = @(& docker context ls --format '{{.Name}}')
    $verb = if ($existing -contains $name) { 'update' } else { 'create' }
    Invoke-Native docker @('context', $verb, $name, '--description', 'Docker Engine in WSL2 (windows-dev-shell)', '--docker', $spec)
    Invoke-Native docker @('context', 'use', $name)
}

function Get-DockerAutostartLink {
    Join-Path ([Environment]::GetFolderPath('Startup')) 'windows-dev-shell docker engine.lnk'
}

function Set-DockerAutostart([string]$RepoRoot, [string]$Distro) {
    $link = Get-DockerAutostartLink
    $engineScript = Join-Path $RepoRoot 'scripts\docker-engine.ps1'
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($link)
    $shortcut.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$engineScript`" start -Distro $Distro"
    $shortcut.WindowStyle = 7  # minimized
    $shortcut.Description = 'Starts the Docker Engine WSL distro (windows-dev-shell)'
    $shortcut.Save()
    Write-Note "Autostart at logon: $link"
}

function Remove-DockerAutostart {
    $link = Get-DockerAutostartLink
    if (Test-Path -LiteralPath $link) {
        Remove-Item -LiteralPath $link
        Write-Note "Removed autostart shortcut $link"
    }
}

function Wait-DockerServer([int]$TimeoutSeconds = 60) {
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $previous = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $version = & docker version --format '{{.Server.Version}}' 2>$null
        $ErrorActionPreference = $previous
        if ($LASTEXITCODE -eq 0 -and $version) { return [string](@($version)[-1]) }
        Start-Sleep -Seconds 2
    }
    throw "docker.exe cannot reach the engine at tcp://127.0.0.1:2376 (see docs/07-troubleshooting.md)"
}

function Install-DockerEngine {
    param(
        [string]$RepoRoot,
        [string]$Distro,
        [string]$BaseDistro,
        [bool]$Autostart = $true
    )
    if (-not (Test-WslAvailable)) {
        throw 'WSL2 is not available. In an elevated PowerShell run "wsl --install --no-distribution", reboot, then run install.ps1 again.'
    }
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw 'docker.exe not found. Run the Scoop step first (packages\scoop.txt contains docker, docker-compose, docker-buildx).'
    }

    if ((Get-WslDistroNames) -notcontains $Distro) {
        Write-Note "Creating WSL distro '$Distro' from $BaseDistro"
        Invoke-Native wsl.exe @('--install', $BaseDistro, '--name', $Distro, '--no-launch')
        if ((Get-WslDistroNames) -notcontains $Distro) {
            throw "WSL distro '$Distro' was not created. Update WSL ('wsl --update'); 'wsl --install --name' needs a current WSL release."
        }
    } else {
        Write-Note "WSL distro '$Distro' already exists"
    }

    $setup = Join-Path $RepoRoot 'scripts\docker\setup-engine.sh'

    Write-Note 'Phase 1: /etc/wsl.conf (systemd, drives at /c, root as default user)'
    Invoke-InDistro $Distro @('bash', (Get-DistroPath $Distro $setup), 'configure')
    Invoke-Native wsl.exe @('--terminate', $Distro)
    Invoke-Native wsl.exe @('--manage', $Distro, '--set-default-user', 'root') -AllowFailure

    Write-Note 'Phase 2: Docker Engine, TLS certificates, TCP listener (apt, takes a few minutes)'
    $certDir = Get-DockerCertDir
    New-Item -ItemType Directory -Force -Path $certDir | Out-Null
    Invoke-InDistro $Distro @('bash', (Get-DistroPath $Distro $setup), 'install', $certDir)

    Write-Note 'Starting the engine (keep-alive process)'
    & (Join-Path $RepoRoot 'scripts\docker-engine.ps1') start -Distro $Distro

    Write-Note "Docker context '$script:DockerContextName' for the native docker.exe"
    Set-DockerContext -CertDir $certDir

    # docker compose (native) rewrites C:\path\to\x in volume definitions to /c/path/to/x,
    # which is exactly where the distro mounts the Windows drives.
    Set-UserEnv 'COMPOSE_CONVERT_WINDOWS_PATHS' '1'

    if ($Autostart) { Set-DockerAutostart -RepoRoot $RepoRoot -Distro $Distro } else { Remove-DockerAutostart }

    $version = Wait-DockerServer
    Write-Note "docker.exe -> Docker Engine $version in WSL distro '$Distro'" Green
}
