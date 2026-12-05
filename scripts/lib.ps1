# Shared helpers for install.ps1, update.ps1 and uninstall.ps1.
# Dot-source this file; it defines functions only.
# Keep this file ASCII-only: Windows PowerShell 5.1 reads BOM-less files as ANSI.

$script:Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$script:BlockBegin = '# >>> windows-dev-shell >>>'
$script:BlockEnd = '# <<< windows-dev-shell <<<'
$script:StepResults = [ordered]@{}

function Write-Step([string]$Message) {
    Write-Host ''
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Write-Note([string]$Message, [ConsoleColor]$Color = [ConsoleColor]::Gray) {
    Write-Host "    $Message" -ForegroundColor $Color
}

function Assert-NotAdmin {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Please run this script from a normal (non-elevated) PowerShell. Scoop installs per user; steps that need elevation ask for it themselves.'
    }
}

# Programs started from an MSIX-packaged app (e.g. a terminal inside the Claude or
# another Store app) see a virtualized %LOCALAPPDATA%: what they create there lands in
# the app's private Packages\<app>\LocalCache and is invisible to every other program.
# The Neovim junction, Windows Terminal fragments etc. would then silently not work.
# Child processes of such an app carry no package identity of their own, so the only
# reliable test is to create a probe folder and see where it really ends up.
function Assert-NotPackaged {
    $probeName = 'windows-dev-shell-probe-' + [guid]::NewGuid().ToString('N')
    $probe = Join-Path $env:LOCALAPPDATA $probeName
    New-Item -ItemType Directory -Path $probe | Out-Null
    try {
        $redirected = Get-ChildItem -LiteralPath (Join-Path $env:LOCALAPPDATA 'Packages') -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "LocalCache\Local\$probeName") } |
            Select-Object -First 1
    } finally {
        Remove-Item -LiteralPath $probe -Force
    }
    if ($redirected) {
        throw ("This PowerShell was started from the packaged app '$($redirected.Name)', which redirects changes " +
            'under %LOCALAPPDATA% into its private folder - other programs (Neovim, Windows Terminal) would not ' +
            'see them. Run the script from Windows Terminal or a PowerShell started from the Start menu.')
    }
}

# Runs a native program, streams its output to the console and throws on a non-zero exit code.
# With -AllowFailure the exit code is left in $LASTEXITCODE for the caller.
function Invoke-Native {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [string[]]$ArgumentList = @(),
        [switch]$AllowFailure
    )
    & $FilePath @ArgumentList | Out-Host
    if ($LASTEXITCODE -ne 0 -and -not $AllowFailure) {
        throw "'$FilePath $($ArgumentList -join ' ')' failed with exit code $LASTEXITCODE"
    }
}

# Reads a package list: one entry per line, '#' starts a comment.
function Read-PackageList([string]$Path) {
    @(Get-Content -LiteralPath $Path |
        ForEach-Object { ($_ -replace '#.*$', '').Trim() } |
        Where-Object { $_ })
}

# Expands 8.3 short names (C:\Users\LUC~1.DRE -> C:\Users\Luc.Dreibholz) so paths
# written into configs and compared with link targets are stable.
function Get-LongPath([string]$Path) {
    if (-not ('DevShell.NativePath' -as [type])) {
        Add-Type -Namespace DevShell -Name NativePath -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
public static extern uint GetLongPathName(string shortPath, System.Text.StringBuilder longPath, uint bufferSize);
'@
    }
    $buffer = New-Object System.Text.StringBuilder 1024
    $length = [DevShell.NativePath]::GetLongPathName($Path, $buffer, [uint32]$buffer.Capacity)
    if ($length -gt 0 -and $length -lt $buffer.Capacity) { return $buffer.ToString() }
    return $Path
}

# C:\Users\me\repo -> /c/Users/me/repo (MSYS2 and the docker WSL distro use the same form)
function ConvertTo-MsysPath([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    if ($full -match '^([A-Za-z]):\\?(.*)$') {
        return '/' + $Matches[1].ToLower() + '/' + ($Matches[2] -replace '\\', '/')
    }
    return ($full -replace '\\', '/')
}

function Add-PathEntry([string]$Directory) {
    if (-not (Test-Path -LiteralPath $Directory)) { return }
    $parts = $env:PATH -split ';'
    if ($parts -notcontains $Directory) { $env:PATH = "$Directory;$env:PATH" }
}

function Set-UserEnv([string]$Name, [string]$Value) {
    if ([Environment]::GetEnvironmentVariable($Name, 'User') -ne $Value) {
        [Environment]::SetEnvironmentVariable($Name, $Value, 'User')
        Write-Note "User environment: $Name=$Value"
    }
    Set-Item -Path "Env:$Name" -Value $Value
}

function Remove-UserEnv([string]$Name) {
    if ($null -ne [Environment]::GetEnvironmentVariable($Name, 'User')) {
        [Environment]::SetEnvironmentVariable($Name, $null, 'User')
        Write-Note "Removed user environment variable $Name"
    }
}

# Moves an existing file, directory or link out of the way: <path>.bak-<timestamp>
function Backup-Path([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return }
    $newName = '{0}.bak-{1}' -f $item.Name, (Get-Date -Format 'yyyyMMdd-HHmmss')
    $newPath = Join-Path (Split-Path -Parent $item.FullName) $newName
    # A plain rename: all or nothing. (Rename-Item in PowerShell 5.1 falls back to
    # copy + delete when a file is locked and can leave a half-copied backup.)
    try {
        if ($item.PSIsContainer) { [IO.Directory]::Move($item.FullName, $newPath) }
        else { [IO.File]::Move($item.FullName, $newPath) }
    } catch {
        throw ("Cannot move $Path to a backup: $($_.Exception.Message) " +
            'Close programs that use it (editor, terminal or Explorer window in that folder) and run the script again.')
    }
    Write-Note "Existing $Path moved to $newName" Yellow
}

function Read-TextLf([string]$File) {
    if (-not (Test-Path -LiteralPath $File)) { return '' }
    return ([IO.File]::ReadAllText($File) -replace "`r`n", "`n")
}

function Get-ManagedBlockPattern {
    '(?s)\n?' + [regex]::Escape($script:BlockBegin) + '.*?' + [regex]::Escape($script:BlockEnd) + '\n?'
}

# Inserts or replaces a marked block in a text file (LF line endings, UTF-8 without BOM).
# Everything outside the markers is left untouched.
# -Position Top moves the block to the beginning of the file, so that the user's own
# settings below it are applied afterwards and win.
function Set-ManagedBlock {
    param(
        [string]$File,
        [string[]]$Lines,
        [ValidateSet('Top', 'Bottom')][string]$Position = 'Bottom'
    )
    $content = Read-TextLf $File
    $block = (@($script:BlockBegin) + $Lines + @($script:BlockEnd)) -join "`n"
    $pattern = Get-ManagedBlockPattern
    if ($Position -eq 'Top') {
        $rest = ([regex]::Replace($content, $pattern, "`n")).Trim("`n")
        $content = if ($rest) { "$block`n`n$rest`n" } else { "$block`n" }
    } elseif ($content -match $pattern) {
        $content = [regex]::Replace($content, $pattern, { param($m) "`n$block`n" })
    } else {
        if ($content -and -not $content.EndsWith("`n")) { $content += "`n" }
        $content += "`n$block`n"
    }
    [IO.File]::WriteAllText($File, $content, $script:Utf8NoBom)
    Write-Note "Updated managed block in $File"
}

function Remove-ManagedBlock([string]$File) {
    $content = Read-TextLf $File
    $pattern = Get-ManagedBlockPattern
    if ($content -notmatch $pattern) { return }
    $content = [regex]::Replace($content, $pattern, "`n")
    [IO.File]::WriteAllText($File, $content, $script:Utf8NoBom)
    Write-Note "Removed managed block from $File"
}

function Test-ManagedBlockFree([string]$File, [string]$Regex) {
    # True if $Regex matches the file content outside of our managed block.
    $content = [regex]::Replace((Read-TextLf $File), (Get-ManagedBlockPattern), "`n")
    return ($content -match $Regex)
}

function Invoke-Step([string]$Name, [scriptblock]$Action) {
    Write-Step $Name
    try {
        & $Action
        $script:StepResults[$Name] = 'OK'
    } catch {
        Write-Note "FAILED: $($_.Exception.Message)" Red
        $script:StepResults[$Name] = "FAILED: $($_.Exception.Message)"
    }
}

function Write-StepSummary {
    Write-Step 'Summary'
    foreach ($key in $script:StepResults.Keys) {
        $value = $script:StepResults[$key]
        $color = if ($value -eq 'OK') { [ConsoleColor]::Green } else { [ConsoleColor]::Red }
        Write-Note ('{0,-40} {1}' -f $key, $value) $color
    }
    return (@($script:StepResults.Values | Where-Object { $_ -ne 'OK' }).Count -eq 0)
}
