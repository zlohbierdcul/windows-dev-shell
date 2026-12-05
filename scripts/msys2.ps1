# MSYS2 installation and configuration. Dot-source after lib.ps1.

# Runs a command in an MSYS2 UCRT64 login shell (bash -lc). The command must not
# contain double quotes (Windows PowerShell 5.1 mangles them for native programs).
function Invoke-Msys2 {
    param(
        [Parameter(Mandatory)][string]$Root,
        [Parameter(Mandatory)][string]$Command,
        [switch]$AllowFailure
    )
    $vars = @{ MSYSTEM = 'UCRT64'; CHERE_INVOKING = '1'; MSYS2_PATH_TYPE = 'minimal' }
    $saved = @{}
    foreach ($key in $vars.Keys) {
        $saved[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
        [Environment]::SetEnvironmentVariable($key, $vars[$key], 'Process')
    }
    try {
        Invoke-Native -FilePath (Join-Path $Root 'usr\bin\bash.exe') -ArgumentList @('-lc', $Command) -AllowFailure:$AllowFailure
    } finally {
        foreach ($key in $vars.Keys) { [Environment]::SetEnvironmentVariable($key, $saved[$key], 'Process') }
    }
}

# MSYS2 uses C:\msys64\home\<user> by default. This makes HOME the Windows profile
# (C:\Users\<user>), so ~/.gitconfig, ~/.ssh, ~/.bashrc are shared with Git for
# Windows and native tools. Same setting as Git for Windows:
#   env     -> %USERPROFILE% (works for local AND domain accounts)
#   windows -> home directory from the user database; for domain accounts without
#              an AD homeDirectory this is empty, so 'windows' alone is not enough
$script:Msys2DbHome = 'db_home: env windows cygwin desc'

function Set-Msys2HomeToWindowsProfile([string]$Root) {
    $file = Join-Path $Root 'etc\nsswitch.conf'
    if (-not (Test-Path -LiteralPath $file)) { throw "$file not found" }
    $text = Read-TextLf $file
    if ($text -match ('(?m)^' + [regex]::Escape($script:Msys2DbHome) + '\s*$')) {
        Write-Note 'MSYS2 HOME already points to the Windows profile'
        return
    }
    if (-not (Test-Path -LiteralPath "$file.orig")) { Copy-Item -LiteralPath $file -Destination "$file.orig" }
    $new = [regex]::Replace($text, '(?m)^db_home:.*$', $script:Msys2DbHome)
    if ($new -eq $text) { $new = $text.TrimEnd("`n") + "`n$($script:Msys2DbHome)`n" }
    [IO.File]::WriteAllText($file, $new, $script:Utf8NoBom)
    Write-Note "Set '$($script:Msys2DbHome)' in $file (original saved as nsswitch.conf.orig)"
}

function Install-Msys2([string]$Root, [string]$ListFile) {
    $bash = Join-Path $Root 'usr\bin\bash.exe'
    if (Test-Path -LiteralPath $bash) {
        Write-Note "MSYS2 found at $Root"
    } else {
        if ($Root -ne 'C:\msys64') {
            throw "MSYS2 not found at $Root. Install it there yourself (https://www.msys2.org) or use the default C:\msys64."
        }
        Write-Note 'Installing MSYS2 via winget (may show a UAC prompt) ...'
        Invoke-Native winget @('install', '--id', 'MSYS2.MSYS2', '--exact', '--source', 'winget',
            '--accept-package-agreements', '--accept-source-agreements')
        if (-not (Test-Path -LiteralPath $bash)) { throw "MSYS2 installation did not create $bash" }
    }

    Set-Msys2HomeToWindowsProfile $Root

    Write-Note 'First start (initialises the pacman keyring if needed)'
    Invoke-Msys2 -Root $Root -Command 'true'

    # The first pass may update the MSYS2 core and then close all MSYS2 processes,
    # which ends with a non-zero exit code. The second pass updates the rest.
    Write-Note 'Updating MSYS2 (pacman -Syuu, two passes)'
    Invoke-Msys2 -Root $Root -Command 'pacman -Syuu --noconfirm' -AllowFailure
    Invoke-Msys2 -Root $Root -Command 'pacman -Syuu --noconfirm'

    $packages = Read-PackageList $ListFile
    # Downloads from the mirrors sometimes break off right after the update: retry,
    # refreshing the package databases first.
    $install = 'pacman -S --needed --noconfirm ' + ($packages -join ' ')
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        Write-Note "Installing packages$(if ($attempt -gt 1) { " (attempt $attempt of 3)" }): $($packages -join ' ')"
        Invoke-Msys2 -Root $Root -Command $install -AllowFailure
        $exitCode = $LASTEXITCODE
        if ($exitCode -eq 0) { return }
        if ($attempt -lt 3) {
            Start-Sleep -Seconds 5
            Invoke-Msys2 -Root $Root -Command 'pacman -Syy --noconfirm' -AllowFailure
        }
    }
    throw "'$install' failed 3 times (last exit code $exitCode)"
}
