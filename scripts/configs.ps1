# Links the configuration in config/ into the user profile. Dot-source after lib.ps1.
# Nothing is copied: the stubs/junctions point into this repository, so 'git pull'
# updates the configuration. Existing files are backed up, never overwritten.

function Install-BashConfig([string]$RepoRoot) {
    $shared = ConvertTo-MsysPath (Join-Path $RepoRoot 'config\bash\bashrc')
    Set-ManagedBlock -File (Join-Path $HOME '.bashrc') -Lines @(
        '# Loads the shared windows-dev-shell bash config. Managed by install.ps1:',
        '# edits inside this block are overwritten. Personal settings: ~/.bashrc.local',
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

function Install-NvimConfig([string]$RepoRoot, [string]$ConfigRepo) {
    $target = Join-Path $env:LOCALAPPDATA 'nvim'

    if ($ConfigRepo) {
        if (Test-Path -LiteralPath (Join-Path $target '.git')) {
            Write-Note "$target is already a git checkout, leaving it alone"
            return
        }
        Backup-Path $target
        Invoke-Native git @('clone', $ConfigRepo, $target)
        return
    }

    $source = Join-Path $RepoRoot 'config\nvim'
    if (Test-JunctionTo -Path $target -Target $source) {
        Write-Note "$target already links to $source"
        return
    }
    Backup-Path $target
    New-Item -ItemType Junction -Path $target -Target $source | Out-Null
    Write-Note "Linked $target -> $source"
}

function Install-TerminalConfig([string]$RepoRoot, [string]$Msys2Root) {
    # WezTerm reads WEZTERM_CONFIG_FILE before ~/.wezterm.lua.
    Set-UserEnv 'WEZTERM_CONFIG_FILE' (Join-Path $RepoRoot 'config\wezterm\wezterm.lua')

    # Windows Terminal picks up JSON fragments from this folder (no settings.json edit needed).
    $fragmentDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\windows-dev-shell'
    New-Item -ItemType Directory -Force -Path $fragmentDir | Out-Null
    $template = [IO.File]::ReadAllText((Join-Path $RepoRoot 'config\windows-terminal\msys2-ucrt64.json'))
    $json = $template.Replace('__MSYS2_ROOT__', ($Msys2Root -replace '\\', '/'))
    [IO.File]::WriteAllText((Join-Path $fragmentDir 'msys2-ucrt64.json'), $json, $script:Utf8NoBom)
    Write-Note "Windows Terminal profile 'MSYS2 UCRT64' written to $fragmentDir"
}

function Install-DevShellConfig {
    param(
        [string]$RepoRoot,
        [string]$Msys2Root,
        [string]$DockerDistro,
        [string]$NvimConfigRepo
    )
    Install-BashConfig -RepoRoot $RepoRoot
    Install-NvimConfig -RepoRoot $RepoRoot -ConfigRepo $NvimConfigRepo
    Install-TerminalConfig -RepoRoot $RepoRoot -Msys2Root $Msys2Root
    Set-UserEnv 'DEVSHELL_MSYS2_ROOT' $Msys2Root
    Set-UserEnv 'DEVSHELL_DOCKER_DISTRO' $DockerDistro
}
