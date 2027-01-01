<#
.SYNOPSIS
  Bootstrap Script for Windows
.DESCRIPTION
  Script that install's the base packages needed for
  the rest of System Bootstrap:
    1. Makes sure winget is available
    2. Installs GnuPG and chezmoi with winget

  Run this first on a new machine (see the README), then open a NEW
  terminal and run "chezmoi init --apply".
.NOTES
  Author: Mike Pruett
  Date: March 26th, 2025
.EXAMPLE
  > Windows-Bootstrap.ps1
#>

[CmdletBinding()]
param ()

$VerbosePreference = "Continue"

function Update-SessionPath {
  # Reload PATH from the registry so tools installed by this script can be
  # used by the steps that follow.
  $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
              [Environment]::GetEnvironmentVariable("Path", "User")
}

function Test-WinGet {
  [bool](Get-Command -Name "winget" -CommandType Application -ErrorAction SilentlyContinue)
}

Write-Verbose "Checking to see if winget is already installed..."
if (Test-WinGet) {
  Write-Verbose "Winget already installed!!!"
} else {
  # App Installer (which provides winget) ships with Windows 10 1809+ and
  # Windows 11, but on a new user profile it is often not registered yet.
  # Registering it is the fix Microsoft documents for that case.
  Write-Verbose "Registering App Installer (winget) for this user..."
  try {
    Add-AppxPackage -RegisterByFamilyName -MainPackage "Microsoft.DesktopAppInstaller_8wekyb3d8bbwe" -ErrorAction Stop
  } catch {
    Write-Verbose "Registering App Installer failed: $($_.Exception.Message)"
  }
  Update-SessionPath

  if (-not (Test-WinGet)) {
    # Fall back to Microsoft's own WinGet PowerShell module, which downloads
    # and installs winget with all of its dependencies.
    Write-Verbose "Installing winget with the Microsoft.WinGet.Client module..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
    Install-Module -Name Microsoft.WinGet.Client -Repository PSGallery -Force -Scope CurrentUser
    Repair-WinGetPackageManager -Latest
    Update-SessionPath
  }

  if (-not (Test-WinGet)) {
    Write-Error ("winget is still not available. Install 'App Installer' from the " +
      "Microsoft Store, then run this script again.")
    return
  }
  Write-Verbose "Winget installed!!!"
}

$Packages = @(
  "GnuPG.GnuPG",
  "twpayne.chezmoi"
)

foreach ($Package in $Packages) {
  # winget list exits with 0 when the package is installed, non-zero when not
  winget list --id $Package --exact --source winget --accept-source-agreements | Out-Null
  if ($LASTEXITCODE -ne 0) {
    Write-Verbose -Message "Install $Package..."
    winget install --silent `
      --id $Package `
      --exact `
      --source winget `
      --accept-source-agreements `
      --accept-package-agreements
  } else {
    Write-Verbose -Message "$Package already installed!"
  }
}

Write-Host ""
Write-Host "Base packages installed. Open a NEW terminal (so chezmoi is on the PATH)," -ForegroundColor Green
Write-Host "then run:  chezmoi init --apply https://github.com/mikepruett3/dotfiles.git" -ForegroundColor Green
