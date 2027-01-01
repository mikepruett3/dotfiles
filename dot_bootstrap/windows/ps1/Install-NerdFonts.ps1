<#
.SYNOPSIS
  Install's a specified Nerd Font into users fonts
.DESCRIPTION
  Searches the latest Nerd Font releases for a specific font, then
  downloads and installs the fonts in the Users Profile.

  Nothing is downloaded (and the GitHub API is not called) when the font is
  already installed.
.NOTES
  Author: Mike Pruett
  Date: March 23rd, 2025
.PARAMETER Name
  The name of the Nerd Font to install (the release asset name without
  .zip, for example Hack, FiraCode, JetBrainsMono)
.EXAMPLE
  # Install the Hack Nerd Fonts set
  > Install-NerdFonts -Name Hack
#>

[CmdletBinding()]
param (
  [Parameter(Mandatory=$True,ValueFromPipeline=$True)]
  [string]
  $Name
)

# Suppress Progress bar for Invoke-WebRequest tasks
$ProgressPreference = "SilentlyContinue"
$VerbosePreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$FontDir  = Join-Path $ENV:LOCALAPPDATA "Microsoft\Windows\Fonts"
$FontKey  = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts"
$ZipFile  = Join-Path $ENV:TEMP "$Name.zip"
$ExtractTo = Join-Path $ENV:TEMP $Name

# Check first, so an installed font needs no network access at all
if (Test-Path -Path (Join-Path $FontDir "*$Name*")) {
  Write-Verbose "$Name Nerd Fonts already installed!!!"
  return
}

# Link to Github API for ryanoasis's nerd fonts repository.
# Invoke-RestMethod returns parsed JSON and does not parse HTML, so it avoids
# the Windows PowerShell "Script Execution Risk" prompt that
# Invoke-WebRequest shows without -UseBasicParsing.
$url = "https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest"

Write-Verbose "Looking up the latest Nerd Fonts release..."
$release = Invoke-RestMethod -Uri $url

Write-Verbose "Locating the matching file url to download..."
$link = $release.assets |
  Where-Object { $_.name -eq "$Name.zip" } |
  Select-Object -ExpandProperty browser_download_url -First 1

if (-not $link) {
  Write-Error "No matching font found for $Name.zip in release $($release.tag_name)"
  return
}

# Creating Fonts directory, if it does not exist
New-Item -ItemType "Directory" -Path $FontDir -Force | Out-Null

Write-Verbose "Downloading $Name.zip ($($release.tag_name)) to $ENV:TEMP..."
if (-not (Test-Path -Path $ZipFile -PathType Leaf)) {
  Invoke-WebRequest -Uri $link -OutFile $ZipFile -UseBasicParsing
}

Write-Verbose "Extracting the $Name.zip file..."
if (-not (Test-Path -Path $ExtractTo -PathType Container)) {
  Expand-Archive -Path $ZipFile -DestinationPath $ExtractTo
}

Write-Verbose "Processing the fonts from $ExtractTo..."
$FontList = Get-ChildItem -Path $ExtractTo -Include ('*.fon','*.otf','*.ttc','*.ttf') -Recurse
foreach ($Font in $FontList) {
  $Target = Join-Path $FontDir $Font.Name
  if (-not (Test-Path -Path $Target -PathType Leaf)) {
    Write-Verbose "Installing font - $($Font.BaseName)"
    Copy-Item -Path $Font.FullName -Destination $FontDir
  }

  if ($null -eq (Get-ItemProperty -Path $FontKey -Name $Font.BaseName -ErrorAction SilentlyContinue)) {
    Write-Verbose "Register font $($Font.BaseName) for current user"
    New-ItemProperty -Path $FontKey -Name $Font.BaseName -PropertyType String -Value $Target | Out-Null
  }
}

Write-Verbose "Cleaning up downloaded files..."
Remove-Item -Path $ExtractTo -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -Path $ZipFile -Force -ErrorAction SilentlyContinue
