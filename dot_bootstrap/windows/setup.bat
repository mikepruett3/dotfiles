@ECHO OFF

REM Elevation check without gsudo: FLTMC only succeeds as administrator.
REM Works on Windows 10 and 11, and on a fresh machine before anything is
REM installed. (NET SESSION is avoided: it also fails when the Server service
REM is stopped, which would cause an endless elevation loop.)
FLTMC >NUL 2>&1
IF %ERRORLEVEL% EQU 0 GOTO :IsElevated

ECHO Admin rights needed. Elevating...
REM An elevated process started with RunAs always begins in System32, so pass
REM the current folder along and change back to it (needed for .\Images\).
SET "BOOTSTRAP_CWD=%CD%"
SET "BOOTSTRAP_SCRIPT=%~f0"
PowerShell -NoProfile -Command "Start-Process -FilePath $env:ComSpec -Verb RunAs -Wait -ArgumentList ('/c cd /d ' + [char]34 + $env:BOOTSTRAP_CWD + [char]34 + ' && ' + [char]34 + $env:BOOTSTRAP_SCRIPT + [char]34)"
IF ERRORLEVEL 1 (
    ECHO Failed to elevate!
)
EXIT /B %ERRORLEVEL%

REM ---------------------------------------------------------------------------
REM Helper subroutines. Each one must end with GOTO :EOF so CALL returns to
REM the caller instead of starting the install list over.
REM ---------------------------------------------------------------------------

:winget
ECHO.
ECHO Installing Package - %~1
REM --no-upgrade: install only if missing, never upgrade an existing package
START "Install Package - %~1" /I /WAIT /B winget.exe install --no-upgrade %~1
GOTO :EOF

REM scoop and npm are .cmd scripts. START runs a .cmd with "cmd /K", which
REM leaves an open prompt that has to be exited by hand, so use CALL instead.
:scoop
ECHO.
ECHO Installing Package - %~1
CALL scoop install %~1
GOTO :EOF

:go
ECHO.
ECHO Installing Go Package - %~1
START "Install Go Package - %~1" /I /WAIT /B go.exe install %~1
GOTO :EOF

:npm
ECHO.
ECHO Installing NPM Package - %~1
CALL npm install -g %~1
GOTO :EOF

:refreshpath
REM Reload PATH from the registry so tools installed earlier in this run
REM (go, node/npm, scoop) can be found by the steps that follow.
REM (The PowerShell path is deliberately unquoted: a FOR /F command that starts
REM with a quote gets its quotes stripped by cmd. %SystemRoot% has no spaces.)
FOR /F "usebackq delims=" %%P IN (`%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')"`) DO SET "PATH=%%P"
GOTO :EOF

:IsElevated

REM If this window was started from PowerShell 7, it inherits pwsh's
REM PSModulePath, and Windows PowerShell 5.1 (used below) then fails to load
REM built-in modules (Get-CimInstance, Set-ExecutionPolicy, ...). Clearing it
REM makes Windows PowerShell rebuild its own default module path.
SET "PSModulePath="

REM Set up sudo: built-in sudo on Windows 11, gsudo on Windows 10.
REM Already elevated here, so run the script directly.
PowerShell -NoProfile -ExecutionPolicy Bypass -File "%UserProfile%\.bootstrap\windows\ps1\Install-Sudo.ps1"

REM Set the Execution Policy for Windows PowerShell 5.1 (its default on
REM Windows client is Restricted, which blocks the profile and its functions).
REM Done early so it is set even if a later step fails. -Force skips the
REM confirmation prompt. PowerShell 7 keeps its own policy (RemoteSigned).
REM If this window inherited a Process-scope Bypass (e.g. started from the
REM README bootstrap command), PowerShell still saves the setting but raises
REM an "overridden by a more specific scope" error; that case is ignored.
PowerShell -NoProfile -Command "try { Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force -ErrorAction Stop } catch [System.Security.SecurityException] { }; Write-Host ('Execution policy (CurrentUser): ' + (Get-ExecutionPolicy -Scope CurrentUser))"

REM Note: "IF ERRORLEVEL 0" is always true (it means errorlevel >= 0), so each
REM section below checks "IF NOT ERRORLEVEL 1" (errorlevel is 0) instead.
WHERE /Q "winget"
IF NOT ERRORLEVEL 1 (
    WHERE /Q "86box"
    IF ERRORLEVEL 1 (
        CALL :winget "86Box.86Box"
    )

    WHERE /Q "age"
    IF ERRORLEVEL 1 (
        CALL :winget "FiloSottile.age"
    )

    WHERE /Q "aria2c"
    IF ERRORLEVEL 1 (
        CALL :winget "aria2.aria2"
    )

    WHERE /Q "aws"
    IF ERRORLEVEL 1 (
        CALL :winget "Amazon.AWSCLI"
    )

    WHERE /Q "bat"
    IF ERRORLEVEL 1 (
        CALL :winget "sharkdp.bat"
    )

    WHERE /Q "btop"
    IF ERRORLEVEL 1 (
        CALL :winget "aristocratos.btop4win"
    )

    WHERE /Q "code"
    IF ERRORLEVEL 1 (
        CALL :winget "Microsoft.VisualStudioCode"
    )

    WHERE /Q "curl"
    IF ERRORLEVEL 1 (
        CALL :winget "cURL.cURL"
    )

    WHERE /Q "dos2unix"
    IF ERRORLEVEL 1 (
        CALL :winget "waterlan.dos2unix"
    )

    WHERE /Q "eza"
    IF ERRORLEVEL 1 (
        CALL :winget "eza-community.eza"
    )

    WHERE /Q "flux"
    IF ERRORLEVEL 1 (
        CALL :winget "FluxCD.Flux"
    )

    WHERE /Q "fzf"
    IF ERRORLEVEL 1 (
        CALL :winget "junegunn.fzf"
    )

    WHERE /Q "git"
    IF ERRORLEVEL 1 (
        CALL :winget "Git.Git"
    )

    WHERE /Q "glow"
    IF ERRORLEVEL 1 (
        CALL :winget "charmbracelet.glow"
    )

    WHERE /Q "go"
    IF ERRORLEVEL 1 (
        CALL :winget "GoLang.Go"
    )

    WHERE /Q "gpg"
    IF ERRORLEVEL 1 (
        CALL :winget "GnuPG.GnuPG"
    )

    WHERE /Q "helm"
    IF ERRORLEVEL 1 (
        CALL :winget "Helm.Helm"
    )

    WHERE /Q "kubectl"
    IF ERRORLEVEL 1 (
        CALL :winget "Kubernetes.kubectl"
    )

    WHERE /Q "java"
    IF ERRORLEVEL 1 (
        CALL :winget "EclipseAdoptium.Temurin.8.JDK"
    )

    WHERE /Q "javaws"
    IF ERRORLEVEL 1 (
        CALL :winget "AdoptOpenJDK.IcedTea-Web"
    )

    WHERE /Q "less"
    IF ERRORLEVEL 1 (
        CALL :winget "jftuga.less"
    )

    WHERE /Q "lf"
    IF ERRORLEVEL 1 (
        CALL :winget "gokcehan.lf"
    )

    WHERE /Q "mediainfo"
    IF ERRORLEVEL 1 (
        CALL :winget "MediaArea.MediaInfo"
    )

    WHERE /Q "mpv"
    IF ERRORLEVEL 1 (
        CALL :winget "mpv-player.mpv"
    )

    WHERE /Q "mutool"
    IF ERRORLEVEL 1 (
        CALL :winget "ArtifexSoftware.mutool"
    )

    WHERE /Q "nano"
    IF ERRORLEVEL 1 (
        CALL :winget "GNU.Nano"
    )

    WHERE /Q "npm"
    IF ERRORLEVEL 1 (
        CALL :winget "OpenJS.NodeJS.LTS"
    )

    WHERE /Q "nvim"
    IF ERRORLEVEL 1 (
        CALL :winget "Neovim.Neovim"
    )

    WHERE /Q "packer"
    IF ERRORLEVEL 1 (
        CALL :winget "Hashicorp.Packer"
    )

    WHERE /Q "procexp"
    IF ERRORLEVEL 1 (
        CALL :winget "Microsoft.Sysinternals.Suite"
    )

    WHERE /Q "putty"
    IF ERRORLEVEL 1 (
        CALL :winget "PuTTY.PuTTY"
    )

    WHERE /Q "py"
    IF ERRORLEVEL 1 (
        CALL :winget "Python.PythonInstallManager"
    )

    WHERE /Q "rclone"
    IF ERRORLEVEL 1 (
        CALL :winget "Rclone.Rclone"
    )

    WHERE /Q "restic"
    IF ERRORLEVEL 1 (
        CALL :winget "Restic.Restic"
    )

    WHERE /Q "rg"
    IF ERRORLEVEL 1 (
        CALL :winget "BurntSushi.ripgrep.MSVC"
    )

    WHERE /Q "rufus"
    IF ERRORLEVEL 1 (
        CALL :winget "Rufus.Rufus"
    )

    WHERE /Q "sops"
    IF ERRORLEVEL 1 (
        CALL :winget "SecretsOPerationS.SOPS"
    )

    WHERE /Q "spacesniffer"
    IF ERRORLEVEL 1 (
        CALL :winget "UderzoSoftware.SpaceSniffer"
    )

    WHERE /Q "starship"
    IF ERRORLEVEL 1 (
        CALL :winget "Starship.Starship"
    )

    WHERE /Q "tofu"
    IF ERRORLEVEL 1 (
        CALL :winget "OpenTofu.Tofu"
    )

    WHERE /Q "yt-dlp"
    IF ERRORLEVEL 1 (
        CALL :winget "yt-dlp.yt-dlp"
        CALL :winget "yt-dlp.FFmpeg"
    )

    WHERE /Q "talosctl"
    IF ERRORLEVEL 1 (
        CALL :winget "Sidero.talosctl"
    )

    WHERE /Q "uv"
    IF ERRORLEVEL 1 (
        CALL :winget "astral-sh.uv"
    )

    WHERE /Q "vlc"
    IF ERRORLEVEL 1 (
        CALL :winget "VideoLAN.VLC"
    )

    WHERE /Q "wget2"
    IF ERRORLEVEL 1 (
        CALL :winget "GNU.Wget2"
    )

    REM Installing additional packages via winget
    CALL :winget "AutoHotkey.AutoHotkey"
    CALL :winget "ScooterSoftware.BeyondCompare.4"
    CALL :winget "Bitwarden.Bitwarden"
    CALL :winget "Ridgecrop.guiformat"
    CALL :winget "NirSoft.IconsExtract"
    CALL :winget "Google.Chrome"
    CALL :winget "HDDGURU.HDDRawCopyTool"
    CALL :winget "Obsidian.Obsidian"
    CALL :winget "Postman.Postman"
    CALL :winget "Devolutions.RemoteDesktopManager"
    CALL :winget "SDAssociation.SDMemoryCardFormatter"
    CALL :winget "SumatraPDF.SumatraPDF"
    CALL :winget "Ubiquiti.IdentityDesktop.Endpoint"
    CALL :winget "RARLab.WinRAR"
    CALL :winget "WinSCP.WinSCP"
)

REM Pick up PATH changes from the winget installs (go, node/npm, ...)
CALL :refreshpath

REM Neovim's node provider, once npm is available
WHERE /Q "npm"
IF NOT ERRORLEVEL 1 (
    CALL npm ls -g neovim >NUL 2>&1
    IF ERRORLEVEL 1 (
        CALL :npm "neovim"
    )
)

REM Install scoop (and its extras/foosel buckets), if missing. Runs after the
REM winget section because scoop buckets need git. Then reload PATH so the
REM scoop section below can find it.
PowerShell -NoProfile -ExecutionPolicy Bypass -File "%UserProfile%\.bootstrap\windows\ps1\Install-Scoop.ps1"
CALL :refreshpath

WHERE /Q "scoop"
IF NOT ERRORLEVEL 1 (
    WHERE /Q "bulkfilechanger"
    IF ERRORLEVEL 1 (
        CALL :scoop "bulkfilechanger"
    )

    WHERE /Q "file"
    IF ERRORLEVEL 1 (
        CALL :scoop "file"
    )

    WHERE /Q "chroma"
    IF ERRORLEVEL 1 (
        CALL :scoop "chroma"
    )
)

WHERE /Q "go"
IF NOT ERRORLEVEL 1 (
    WHERE /Q "ansiart2utf8"
    IF ERRORLEVEL 1 (
        CALL :go "github.com/BourgeoisBear/ansiart2utf8/ansiart2utf8@latest"
    )

    WHERE /Q "ascii-image-converter"
    IF ERRORLEVEL 1 (
        CALL :go "github.com/TheZoraiz/ascii-image-converter@latest"
    )

    WHERE /Q "go-launcher"
    IF ERRORLEVEL 1 (
        CALL :go "github.com/mikepruett3/go-launcher@latest"
    )

    WHERE /Q "imgconv"
    IF ERRORLEVEL 1 (
        CALL :go "github.com/mikepruett3/imgconv@latest"
    )
)

REM Installing Nerd Fonts, if missing
PowerShell -ExecutionPolicy Bypass -File "%UserProfile%\.bootstrap\windows\ps1\Install-NerdFonts.ps1" -Name "Hack"

REM Copy Images from MinIO, if missing
IF NOT EXIST .\Images\ MKDIR .\Images\
IF NOT EXIST .\Images\wallpapers\ rclone copy wasabi:images-mp .\Images\

REM Import Registry entries
REG IMPORT %USERPROFILE%\.bootstrap\windows\registry\add-vscode-context-menu.reg
REG IMPORT %USERPROFILE%\.bootstrap\windows\registry\cmdhere.reg

ECHO.
ECHO Bootstrap complete. Open a new terminal to pick up PATH changes.

EXIT /B
