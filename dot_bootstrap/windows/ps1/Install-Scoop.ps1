<#
.SYNOPSIS
  Install's the command-line installer, scoop
.DESCRIPTION
  Download's and installs scoop for the current user, then adds the extras
  and foosel buckets.

  setup.bat runs this elevated. Scoop's installer refuses to run as
  administrator unless -RunAsAdmin is passed, so that is added when needed.
  Scoop still installs into the current user's profile (~\scoop).
.NOTES
  Author: Mike Pruett
  Date: March 23rd, 2025
.EXAMPLE
  > Install-Scoop
#>

[CmdletBinding()]
param ()

$VerbosePreference = "Continue"

function Update-SessionPath {
  # Reload PATH from the registry so a freshly installed scoop can be used
  # by the bucket commands below.
  $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
              [Environment]::GetEnvironmentVariable("Path", "User")
}

Write-Verbose "Checking to see if scoop is already installed..."
# No -CommandType filter: scoop is a .ps1 script (with .cmd shims), so an
# Application-only lookup can miss it.
if (Get-Command -Name "scoop" -ErrorAction SilentlyContinue) {
  Write-Verbose "scoop already installed!!!"
} else {
  Write-Verbose "Installing scoop package manager..."
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $Installer = Invoke-RestMethod -Uri "https://get.scoop.sh"

  $IsElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
  if ($IsElevated) {
    & ([scriptblock]::Create($Installer)) -RunAsAdmin
  } else {
    & ([scriptblock]::Create($Installer))
  }
  Update-SessionPath
}

if (-not (Get-Command -Name "scoop" -ErrorAction SilentlyContinue)) {
  Write-Warning "scoop is not available after install, skipping buckets."
  return
}

# Buckets are git repositories, so git must be installed (setup.bat installs
# it with winget before calling this script).
$Buckets = @{
  "extras" = $null
  "nirsoft" = $null
  "foosel" = "https://github.com/foosel/scoop-bucket"
}
$Existing = @(scoop bucket list | ForEach-Object { $_.Name })

foreach ($Bucket in $Buckets.Keys) {
  if ($Existing -contains $Bucket) {
    Write-Verbose -Message "Bucket $Bucket already added! Skipping..."
    continue
  }
  Write-Verbose -Message "Adding Bucket $Bucket to scoop..."
  if ($Buckets[$Bucket]) {
    scoop bucket add $Bucket $Buckets[$Bucket]
  } else {
    scoop bucket add $Bucket
  }
}
