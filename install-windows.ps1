<#
.SYNOPSIS
  Installs (or removes) UNIA MOD into Traktor Pro 4 on Windows (tested against the 4.5.x and 4.6.0 QML layouts).

.DESCRIPTION
  On Windows Traktor loads its controller QML from "<Traktor folder>\Resources64\qml", NOT from "Resources".
  This script:
    1. Optionally makes a copy of the Traktor folder ("Traktor Pro 4 UNIA") so the original stays stock.
    2. Backs up the stock qml folder once (qml.stock-<version>).
    3. Merges this repo's Resources\qml over Resources64\qml.

  Run it from an elevated PowerShell (Program Files needs admin rights).

.EXAMPLE
  .\install-windows.ps1 -MakeCopy          # recommended: patch a copy named "Traktor Pro 4 UNIA"
  .\install-windows.ps1                    # patch the installed Traktor in place
  .\install-windows.ps1 -Restore           # put the stock qml back
#>
param(
  [string]$TraktorDir = "",
  [switch]$MakeCopy,
  [string]$CopyName = "Traktor Pro 4 UNIA",
  [switch]$Restore
)

$ErrorActionPreference = "Stop"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
  Write-Host "Run this script from PowerShell opened as Administrator." -ForegroundColor Red
  exit 1
}

if ($TraktorDir -eq "") {
  $reg = Get-ItemProperty "HKLM:\SOFTWARE\Native Instruments\Traktor Pro 4" -ErrorAction SilentlyContinue
  if ($reg -and $reg.InstallDir) { $TraktorDir = $reg.InstallDir.TrimEnd('\') }
  else { $TraktorDir = "C:\Program Files\Native Instruments\Traktor Pro 4" }
}

$exe = Join-Path $TraktorDir "Traktor Pro 4.exe"
if (-not (Test-Path $exe)) {
  Write-Host "Traktor not found at '$TraktorDir'. Pass -TraktorDir." -ForegroundColor Red
  exit 1
}
$version = ((Get-Item $exe).VersionInfo.ProductVersion -replace '\s+', '.').Trim('.')
Write-Host "Traktor found: $TraktorDir (version $version)"

if (Get-Process -Name "Traktor Pro 4" -ErrorAction SilentlyContinue) {
  Write-Host "Close Traktor before installing." -ForegroundColor Red
  exit 1
}

if ($MakeCopy) {
  $target = Join-Path (Split-Path $TraktorDir -Parent) $CopyName
  if (Test-Path $target) {
    $copyExe = Join-Path $target "Traktor Pro 4.exe"
    $copyVersion = if (Test-Path $copyExe) { ((Get-Item $copyExe).VersionInfo.ProductVersion -replace '\s+', '.').Trim('.') } else { "" }
    if ($copyVersion -ne $version) {
      # The copy is an older Traktor (e.g. 4.5.1 while the original is now 4.6.0): keep it under a versioned name.
      $old = "$target $copyVersion"
      if (Test-Path $old) {
        Write-Host "'$old' already exists. Move or delete it and run again." -ForegroundColor Red
        exit 1
      }
      Write-Host "Existing copy is Traktor $copyVersion; keeping it as '$old'."
      Rename-Item $target (Split-Path $old -Leaf)
    } else {
      Write-Host "Using existing copy '$target'."
    }
  }
  if (-not (Test-Path $target)) {
    Write-Host "Copying Traktor to '$target' ..."
    Copy-Item $TraktorDir $target -Recurse
  }
  $TraktorDir = $target
}

$qmlDir = Join-Path $TraktorDir "Resources64\qml"
if (-not (Test-Path $qmlDir)) {
  Write-Host "'$qmlDir' does not exist. Is this a Windows Traktor Pro 4 install?" -ForegroundColor Red
  exit 1
}
$backupDir = Join-Path $TraktorDir ("Resources64\qml.stock-" + $version)

if ($Restore) {
  if (-not (Test-Path $backupDir)) {
    Write-Host "No backup found at '$backupDir'." -ForegroundColor Red
    exit 1
  }
  Remove-Item $qmlDir -Recurse -Force
  Copy-Item $backupDir $qmlDir -Recurse
  Write-Host "Stock qml restored from '$backupDir'." -ForegroundColor Green
  exit 0
}

if (-not (Test-Path $backupDir)) {
  Write-Host "Backing up stock qml to '$backupDir' ..."
  Copy-Item $qmlDir $backupDir -Recurse
} else {
  Write-Host "Backup already exists: '$backupDir' (left untouched)."
}

$modQml = Join-Path $PSScriptRoot "Resources\qml"
if (-not (Test-Path $modQml)) {
  Write-Host "Mod files not found at '$modQml'. Run the script from the repo folder." -ForegroundColor Red
  exit 1
}

Write-Host "Copying UNIA MOD into '$qmlDir' ..."
# robocopy: /E copies subfolders, existing files are overwritten, stock-only files are kept (merge).
robocopy $modQml $qmlDir /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) {
  Write-Host "robocopy failed (exit code $LASTEXITCODE)." -ForegroundColor Red
  exit 1
}

Write-Host "UNIA MOD installed in '$TraktorDir'." -ForegroundColor Green
Write-Host "Start Traktor from: $(Join-Path $TraktorDir 'Traktor Pro 4.exe')"

exit 0
