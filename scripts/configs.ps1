# Links the configuration in config/ into the user profile. Dot-source after lib.ps1.
# Nothing is copied: the stubs/junctions point into this repository, so 'git pull'
# updates the configuration. Existing files are backed up, never overwritten.

function Install-BashConfig([string]$RepoRoot) {
    $shared = ConvertTo-MsysPath (Join-Path $RepoRoot 'config\bash\bashrc')
    # At the top: everything you write below the block (prompt, aliases, ...) is
    # applied afterwards and therefore overrides the shared defaults.
    Set-ManagedBlock -Position Top -File (Join-Path $HOME '.bashrc') -Lines @(
        '# Loads the shared windows-dev-shell bash config. Managed by install.ps1:',
        '# edits inside this block are overwritten. Your own settings go BELOW this',
        '# block and override the shared defaults.',
        "if [ -r '$shared' ]; then . '$shared'; fi"
    )

    # Login shells (MSYS2, Git Bash) read ~/.bash_profile, not ~/.bashrc.
    $profileFile = Join-Path $HOME '.bash_profile'
    if (Test-ManagedBlockFree -File $profileFile -Regex '\.bashrc') {
        Write-Note '~/.bash_profile already loads ~/.bashrc'
    } else {
        Set-ManagedBlock -File $profileFile -Lines @(
            '# Login shells (MSYS2, Git Bash) also load ~/.bashrc. Managed by install.ps1.',
            'if [ -r ~/.bashrc ]; then . ~/.bashrc; fi'
        )
    }
}

function Test-JunctionTo([string]$Path, [string]$Target) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item -or $item.LinkType -ne 'Junction') { return $false }
    $normalized = (Get-LongPath $Target).TrimEnd('\')
    return [bool](@($item.Target) | Where-Object { (Get-LongPath $_).TrimEnd('\') -ieq $normalized })
}

# A running Neovim keeps files in its config folder open, so it cannot be moved.
function Assert-NvimNotRunning([string]$ConfigDir) {
    if (-not (Test-Path -LiteralPath $ConfigDir)) { return }
    $running = @(Get-Process -Name nvim -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
        throw ("Neovim is running (PID $(($running | ForEach-Object Id) -join ', ')). Close all Neovim windows and run " +
            "install.ps1 again - the existing config in $ConfigDir will then be moved to a backup.")
    }
}

function Install-NvimConfig([string]$RepoRoot, [string]$ConfigRepo) {
    $target = Join-Path $env:LOCALAPPDATA 'nvim'

    # A git checkout is a config that is maintained on its own: never replace it.
    if (Test-Path -LiteralPath (Join-Path $target '.git')) {
        Write-Note "$target is a git-managed Neovim config, leaving it alone"
        Write-Note 'MSYS2 shell integration for it: see docs/04-neovim.md' DarkGray
        return
    }

    if ($ConfigRepo) {
        Assert-NvimNotRunning $target
        Backup-Path $target
        Invoke-Native git @('clone', $ConfigRepo, $target)
        return
    }

    $source = Join-Path $RepoRoot 'config\nvim'
    if (Test-JunctionTo -Path $target -Target $source) {
        Write-Note "$target already links to $source"
        return
    }
    Assert-NvimNotRunning $target
    Backup-Path $target
    New-Item -ItemType Junction -Path $target -Target $source | Out-Null
    Write-Note "Linked $target -> $source"
}

$script:WtProfileGuid = '{4a6d6b3e-8f2b-4c1e-9b7a-3d5e2f1c0a91}'  # same as in the fragment JSON

function Get-WindowsTerminalSettingsFiles {
    @(
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
    ) | Where-Object { Test-Path -LiteralPath $_ }
}

# Makes "MSYS2 UCRT64" the default profile. Only the value of "defaultProfile" is
# replaced (settings.json may contain comments, so it is not parsed and rewritten).
function Set-WindowsTerminalDefaultProfile {
    $files = @(Get-WindowsTerminalSettingsFiles)
    if ($files.Count -eq 0) {
        Write-Note 'Windows Terminal settings not found (start Windows Terminal once, then run install.ps1 again)' Yellow
        return
    }
    foreach ($file in $files) {
        $text = [IO.File]::ReadAllText($file)
        $pattern = '("defaultProfile"\s*:\s*")[^"]*(")'
        if ($text -match ('"defaultProfile"\s*:\s*"' + [regex]::Escape($script:WtProfileGuid) + '"')) {
            Write-Note "Windows Terminal default profile is already 'MSYS2 UCRT64'"
            continue
        }
        if ($text -notmatch $pattern) {
            Write-Note "No defaultProfile entry in $file - set it in Windows Terminal: Settings > Startup" Yellow
            continue
        }
        Copy-Item -LiteralPath $file -Destination ('{0}.bak-{1}' -f $file, (Get-Date -Format 'yyyyMMdd-HHmmss'))
        $new = [regex]::Replace($text, $pattern, '${1}' + $script:WtProfileGuid + '${2}')
        [IO.File]::WriteAllText($file, $new, $script:Utf8NoBom)
        Write-Note "Windows Terminal default profile set to 'MSYS2 UCRT64' (backup next to $file)"
    }
}

function Install-TerminalConfig([string]$RepoRoot, [string]$Msys2Root) {
    # Windows Terminal picks up JSON fragments from this folder (no settings.json edit needed).
    $fragmentDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\windows-dev-shell'
    New-Item -ItemType Directory -Force -Path $fragmentDir | Out-Null
    $template = [IO.File]::ReadAllText((Join-Path $RepoRoot 'config\windows-terminal\msys2-ucrt64.json'))
    $json = $template.Replace('__MSYS2_ROOT__', ($Msys2Root -replace '\\', '/'))
    [IO.File]::WriteAllText((Join-Path $fragmentDir 'msys2-ucrt64.json'), $json, $script:Utf8NoBom)
    Write-Note "Windows Terminal profile 'MSYS2 UCRT64' written to $fragmentDir"
    Set-WindowsTerminalDefaultProfile

    # WezTerm is optional (not in packages\scoop.txt): configure it only if installed.
    if (Get-Command wezterm -ErrorAction SilentlyContinue) {
        Set-UserEnv 'WEZTERM_CONFIG_FILE' (Join-Path $RepoRoot 'config\wezterm\wezterm.lua')
    }
}

function Install-DevShellConfig {
    param(
        [string]$RepoRoot,
        [string]$Msys2Root,
        [string]$DockerDistro,
        [string]$NvimConfigRepo
    )
    Install-BashConfig -RepoRoot $RepoRoot
    Install-TerminalConfig -RepoRoot $RepoRoot -Msys2Root $Msys2Root
    Set-UserEnv 'DEVSHELL_MSYS2_ROOT' $Msys2Root
    Set-UserEnv 'DEVSHELL_DOCKER_DISTRO' $DockerDistro
    # Last: the only part that can fail because of a running program.
    Install-NvimConfig -RepoRoot $RepoRoot -ConfigRepo $NvimConfigRepo
}
