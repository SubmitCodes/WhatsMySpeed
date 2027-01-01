<#
.SYNOPSIS
    Builds the WhatsMySpeed per-user Windows Setup installer using Inno Setup 6.

.DESCRIPTION
    Builds WhatsMySpeed.exe via build.ps1 (unless -ExePath is supplied, e.g. for a
    pre-signed executable from SignPath) and compiles installer\inno\WhatsMySpeed.iss
    into an installer .exe under -OutDir.
#>
param(
    [string]$Version = "",
    [string]$ExePath = "",
    [string]$OutDir = "dist\setup",
    [string]$OutName = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = $PSScriptRoot
$issPath = Join-Path $repoRoot "installer\inno\WhatsMySpeed.iss"
if (-not (Test-Path $issPath)) {
    throw "Inno Setup script not found at $issPath"
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    $cfgContent = Get-Content -Path (Join-Path $repoRoot "internal\config\config.go") -Raw
    if ($cfgContent -notmatch 'AppVersion\s*=\s*"([^"]+)"') {
        throw "Could not determine AppVersion from internal\config\config.go"
    }
    $Version = $Matches[1]
}
if ($Version -notmatch '\A\d+\.\d+\.\d+\z') {
    throw "Invalid -Version '$Version'. Expected format X.Y.Z."
}

$resolvedExe = ""
if ([string]::IsNullOrWhiteSpace($ExePath)) {
    & (Join-Path $repoRoot "build.ps1")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $resolvedExe = Join-Path $repoRoot "WhatsMySpeed.exe"
} else {
    $resolvedExe = if ([System.IO.Path]::IsPathRooted($ExePath)) { $ExePath } else { Join-Path $repoRoot $ExePath }
}
if (-not (Test-Path $resolvedExe)) {
    throw "Source executable not found at $resolvedExe"
}

$resolvedOutDir = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path $repoRoot $OutDir }
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null

if ([string]::IsNullOrWhiteSpace($OutName)) {
    $OutName = "WhatsMySpeed-v$Version-win-x64-setup"
}

$isccCandidates = @(
    (Get-Command ISCC.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
)
$iscc = $isccCandidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) {
    throw "Inno Setup 6 (ISCC.exe) not found. Install it via 'winget install JRSoftware.InnoSetup' or 'choco install innosetup'."
}

Write-Host "Building setup installer with $iscc..."
& $iscc `
    "/DAppVersion=$Version" `
    "/DSourceExe=$resolvedExe" `
    "/DOutputDir=$resolvedOutDir" `
    "/DOutputBaseFilename=$OutName" `
    $issPath
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$setupPath = Join-Path $resolvedOutDir "$OutName.exe"
if (-not (Test-Path $setupPath)) {
    throw "Expected setup executable not found at $setupPath"
}
$item = Get-Item $setupPath
Write-Host ("Built {0} ({1:N2} MB)" -f $item.FullName, ($item.Length / 1MB))
