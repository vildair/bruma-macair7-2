# Utilidades compartidas por los scripts de PowerShell de tools/.

$script:RepoRoot   = Split-Path -Parent $PSScriptRoot
$script:WslDistro  = 'archlinux'

# wsl.exe escribe en UTF-16 salvo que se le pida UTF-8.
$env:WSL_UTF8 = '1'

function ConvertTo-WslPath([string]$WindowsPath) {
    $full = [System.IO.Path]::GetFullPath($WindowsPath)
    $drive = $full.Substring(0, 1).ToLower()
    $rest = $full.Substring(2) -replace '\\', '/'
    return "/mnt/$drive$rest"
}

function Test-WslDistro {
    $list = & wsl.exe --list --quiet 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $list) { return $false }
    return [bool]($list | Where-Object { $_.Trim() -eq $script:WslDistro })
}
