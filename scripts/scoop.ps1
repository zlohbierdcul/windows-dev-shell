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

function Test-ScoopApp([string]$Name) {
    Test-Path -LiteralPath (Join-Path (Get-ScoopRoot) "apps\$Name\current")
}

# Installs every entry of the package list. Entries look like 'ripgrep' or 'extras/wezterm';
# missing buckets are added automatically. Already installed apps are skipped
# (upgrades are done by update.ps1).
function Install-ScoopPackages([string]$ListFile) {
    Install-Scoop

    # Scoop needs git for buckets. Reuse an existing Git for Windows if there is one.
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Note 'Installing git (needed for scoop buckets)'
        scoop install git | Out-Host
    }

    $packages = Read-PackageList $ListFile
    $buckets = @($packages | Where-Object { $_ -like '*/*' } | ForEach-Object { $_.Split('/')[0] } | Sort-Object -Unique)
    foreach ($bucket in $buckets) {
        if (Test-Path -LiteralPath (Join-Path (Get-ScoopRoot) "buckets\$bucket")) { continue }
        Write-Note "Adding scoop bucket '$bucket'"
        scoop bucket add $bucket | Out-Host
    }

    $failed = @()
    foreach ($package in $packages) {
        $name = $package.Split('/')[-1]
        if (Test-ScoopApp $name) {
            Write-Note "$name is already installed"
            continue
        }
        Write-Note "Installing $package"
        scoop install $package | Out-Host
        if (-not (Test-ScoopApp $name)) { $failed += $package }
    }
    Add-PathEntry (Join-Path (Get-ScoopRoot) 'shims')
    if ($failed.Count -gt 0) { throw "scoop could not install: $($failed -join ', ')" }
}
