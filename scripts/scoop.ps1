# Scoop installation and package list handling. Dot-source after lib.ps1.

function Get-ScoopRoot {
    if ($env:SCOOP) { return $env:SCOOP }
    return (Join-Path $env:USERPROFILE 'scoop')
}

function Install-Scoop {
    Add-PathEntry (Join-Path (Get-ScoopRoot) 'shims')
    if (Get-Command scoop -ErrorAction SilentlyContinue) {
        Write-Note 'Scoop is already installed'
        return
    }
    Write-Note 'Installing Scoop from https://get.scoop.sh ...'
    Invoke-RestMethod -Uri 'https://get.scoop.sh' | Invoke-Expression
    Add-PathEntry (Join-Path (Get-ScoopRoot) 'shims')
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        throw 'Scoop installation failed (scoop command not found afterwards).'
    }
}

# Returns the first font file whose name starts with $Prefix in the per-user or the
# system font folder, or $null. A font installed by hand (double-click, "Install")
# is often read-only or held open by a running terminal; the nerd-fonts installer
# script then fails with "access denied" when it copies over it.
function Find-InstalledFont([string]$Prefix) {
    foreach ($dir in @((Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'), (Join-Path $env:windir 'Fonts'))) {
        $file = Get-ChildItem -LiteralPath $dir -Filter "$Prefix*" -File -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($file) { return $file.FullName }
    }
    return $null
}

# App name of a list entry: 'extras/lazygit' -> 'lazygit',
# '...\scoop-manifests\docker-credential-wincred.json' -> 'docker-credential-wincred'.
function Get-ScoopAppName([string]$Package) {
    if ($Package -like '*.json') { return [IO.Path]::GetFileNameWithoutExtension($Package) }
    return $Package.Split('/')[-1]
}

function Test-ScoopApp([string]$Name) {
    Test-Path -LiteralPath (Join-Path (Get-ScoopRoot) "apps\$Name\current")
}

# A failed install leaves apps\<name>\<version> without 'current'; scoop then refuses
# to install again until the app is uninstalled. Also drops partial downloads.
function Remove-FailedScoopApp([string]$Name) {
    $appDir = Join-Path (Get-ScoopRoot) "apps\$Name"
    if ((Test-Path -LiteralPath $appDir) -and -not (Test-ScoopApp $Name)) {
        Write-Note "Cleaning up failed previous install of $Name" Yellow
        scoop uninstall $Name | Out-Host
        scoop cache rm $Name | Out-Host
    }
}

# Installs every entry of the package list. Entries look like 'ripgrep' or 'extras/lazygit';
# missing buckets are added automatically. An entry ending in .json is a Scoop manifest
# in this repo, relative to the list file (for apps no bucket provides).
# Already installed apps are skipped
# (upgrades are done by update.ps1).
function Install-ScoopPackages([string]$ListFile) {
    Install-Scoop

    # Scoop needs git for buckets. Reuse an existing Git for Windows if there is one.
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Note 'Installing git (needed for scoop buckets)'
        scoop install git | Out-Host
    }

    # Entry format: "<bucket/>app [if-missing:<command>] [if-font-missing:<file prefix>]"
    $packages = @()
    foreach ($entry in (Read-PackageList $ListFile)) {
        $parts = $entry -split '\s+'
        if ($parts[0] -like '*.json') {
            $parts[0] = Join-Path (Split-Path -Parent $ListFile) $parts[0]
        }
        $fontCondition = $parts | Where-Object { $_ -like 'if-font-missing:*' } | Select-Object -First 1
        if ($fontCondition -and -not (Test-ScoopApp (Get-ScoopAppName $parts[0]))) {
            $font = Find-InstalledFont $fontCondition.Substring('if-font-missing:'.Length)
            if ($font) {
                Write-Note "$($parts[0]): skipped, font already installed ($font)"
                continue
            }
        }
        $condition = $parts | Where-Object { $_ -like 'if-missing:*' } | Select-Object -First 1
        if ($condition) {
            $command = $condition.Substring('if-missing:'.Length)
            $found = Get-Command $command -CommandType Application -ErrorAction SilentlyContinue |
                Where-Object { $_.Source -notlike '*\WindowsApps\*' } |   # Store "python" alias is no real install
                Select-Object -First 1
            if ($found -and -not (Test-ScoopApp (Get-ScoopAppName $parts[0]))) {
                Write-Note "$($parts[0]): skipped, '$command' already present ($($found.Source))"
                continue
            }
        }
        $packages += $parts[0]
    }
    $buckets = @($packages | Where-Object { $_ -like '*/*' -and $_ -notlike '*.json' } | ForEach-Object { $_.Split('/')[0] } | Sort-Object -Unique)
    foreach ($bucket in $buckets) {
        if (Test-Path -LiteralPath (Join-Path (Get-ScoopRoot) "buckets\$bucket")) { continue }
        Write-Note "Adding scoop bucket '$bucket'"
        scoop bucket add $bucket | Out-Host
    }

    $failed = @()
    foreach ($package in $packages) {
        $name = Get-ScoopAppName $package
        if (Test-ScoopApp $name) {
            Write-Note "$name is already installed"
            continue
        }
        # Downloads from GitHub sometimes break off (proxy, flaky connection): retry.
        for ($attempt = 1; $attempt -le 3; $attempt++) {
            Remove-FailedScoopApp $name
            Write-Note "Installing $package$(if ($attempt -gt 1) { " (attempt $attempt of 3)" })"
            # scoop runs in this session, so an error in an installer script throws here
            # (ErrorActionPreference = Stop). Count it as a failed attempt instead of
            # aborting the remaining packages.
            try {
                scoop install $package | Out-Host
            } catch {
                Write-Note "scoop install $package failed: $($_.Exception.Message)" Yellow
            }
            if (Test-ScoopApp $name) { break }
            Start-Sleep -Seconds 3
        }
        if (-not (Test-ScoopApp $name)) {
            Remove-FailedScoopApp $name
            $failed += $package
        }
    }
    Add-PathEntry (Join-Path (Get-ScoopRoot) 'shims')
    if ($failed.Count -gt 0) { throw "scoop could not install: $($failed -join ', ')" }
}
