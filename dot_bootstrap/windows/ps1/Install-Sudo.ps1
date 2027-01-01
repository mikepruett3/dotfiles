<#
.SYNOPSIS
  Sets up sudo for the current version of Windows
.DESCRIPTION
  Windows 11 ships its own sudo (24H2 / build 26100 and later). On Windows 11
  this script never installs gsudo; it only makes sure the built-in sudo is
  enabled in Inline (normal) mode.

  Windows 10 has no built-in sudo, so gerardog's gsudo is installed with
  winget if it is not already present.

  Run elevated: changing the built-in sudo mode requires administrator
  rights. The bootstrap scripts start it with -Verb RunAs.
.NOTES
  Author: Mike Pruett
  Date: March 23rd, 2025
.EXAMPLE
  > Install-Sudo
#>

[CmdletBinding()]
param ()

$VerbosePreference = "Continue"

Write-Verbose "Getting OS version information..."
$OS = Get-CimInstance Win32_OperatingSystem
$BUILD = [int]$OS.BuildNumber
Write-Verbose "OS Version: $($OS.Caption) (build $BUILD)"

# Windows 11 client builds start at 22000. ProductType 1 = workstation, which
# excludes Windows Server (its captions and builds overlap with Windows 11).
# The caption is not used for detection because it is localized.
$IS_WINDOWS_11 = ($OS.ProductType -eq 1) -and ($BUILD -ge 22000)

if ($IS_WINDOWS_11) {
  Write-Verbose "Windows 11 detected, using the built-in sudo (gsudo is not installed)."

  # Call the real built-in sudo by full path, so a gsudo "sudo" alias on the
  # PATH can never be picked up by mistake.
  $BUILTIN_SUDO = Join-Path $env:SystemRoot "System32\sudo.exe"
  if (-not (Test-Path $BUILTIN_SUDO)) {
    Write-Warning ("Built-in sudo was not found. It requires Windows 11 24H2 " +
      "(build 26100) or later; this machine is build $BUILD. Update Windows, " +
      "then run this script again.")
    Return
  }

  # Sudo mode lives in the registry: 0 = disabled, 1 = new window,
  # 2 = input disabled, 3 = Inline (normal). Reading it here avoids parsing
  # the localized output of "sudo config".
  $SUDO_KEY = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Sudo"
  $CURRENT_MODE = (Get-ItemProperty -Path $SUDO_KEY -Name Enabled -ErrorAction SilentlyContinue).Enabled
  Write-Verbose "Current sudo mode: $(if ($null -eq $CURRENT_MODE) { 'not set' } else { $CURRENT_MODE })"

  if ($CURRENT_MODE -eq 3) {
    Write-Verbose "Sudo is already enabled in Inline (normal) mode!!!"
    Return
  }

  $IS_ELEVATED = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
  if (-not $IS_ELEVATED) {
    Write-Warning ("Changing the sudo mode needs administrator rights. Run this " +
      "script elevated, or enable it in Settings > System > For developers > Enable sudo.")
    Return
  }

  Write-Verbose "Enabling Inline (normal) mode for sudo..."
  & $BUILTIN_SUDO config --enable normal
  Return
}

Write-Verbose "Windows 10 (or Windows Server) detected, checking for gsudo..."
if (Get-Command -Name "gsudo" -CommandType Application -ErrorAction SilentlyContinue) {
  Write-Verbose "gsudo already installed!!!"
} else {
  Write-Verbose "Installing gsudo..."
  winget install --id gerardog.gsudo --exact --source winget
}
