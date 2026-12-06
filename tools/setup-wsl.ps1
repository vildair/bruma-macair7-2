#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Prepara el entorno de build: WSL2 + Arch Linux oficial + base-devel.
.DESCRIPTION
    Es idempotente: se puede ejecutar varias veces. Si activa componentes de
    Windows que necesitan reinicio, se detiene y pide reiniciar; después basta
    con volver a ejecutarlo.
#>
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

# 1. Componentes de Windows que necesita WSL2
$needsReboot = $false
foreach ($feature in 'Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform') {
    $state = (Get-WindowsOptionalFeature -Online -FeatureName $feature).State
    if ($state -ne 'Enabled') {
        Write-Host "Activando $feature..." -ForegroundColor Cyan
        $result = Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart
        if ($result.RestartNeeded) { $needsReboot = $true }
    }
}
if ($needsReboot) {
    Write-Host "`nReinicia Windows y vuelve a ejecutar este script." -ForegroundColor Yellow
    exit 0
}

# 2. WSL actualizado (se descarga de la web: vale también sin Microsoft Store)
Write-Host 'Actualizando WSL...' -ForegroundColor Cyan
& wsl.exe --update --web-download
& wsl.exe --set-default-version 2 | Out-Null

# 3. Distro oficial de Arch Linux
if (-not (Test-WslDistro)) {
    Write-Host "Instalando la distro WSL '$WslDistro'..." -ForegroundColor Cyan
    & wsl.exe --install $WslDistro --web-download --no-launch
    if ($LASTEXITCODE -ne 0) { throw "No se pudo instalar '$WslDistro' en WSL." }
}

# 4. Preparar Arch: herramientas para construir paquetes
$wslRepo = ConvertTo-WslPath $RepoRoot
Write-Host 'Preparando Arch Linux (base-devel)...' -ForegroundColor Cyan
& wsl.exe -d $WslDistro -u root -- bash "$wslRepo/tools/wsl-bootstrap.sh"
if ($LASTEXITCODE -ne 0) { throw 'Fallo al preparar Arch Linux dentro de WSL.' }

Write-Host "`nEntorno listo. Los paquetes se construyen con makepkg dentro de WSL, como usuario normal (no root)." -ForegroundColor Green
