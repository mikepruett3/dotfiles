function Update-SessionEnvironment {
    <#
    .SYNOPSIS
    Reload environment variables from the registry into this session.

    .DESCRIPTION
    A replacement for Chocolatey's refreshenv. After installing software
    (winget, scoop, an MSI, ...) the new PATH and other variables are only
    in the registry; this pulls them into the current PowerShell session so
    a new terminal is not needed.

    - Machine variables are loaded first, then User variables (User wins,
      like Windows does for a new process).
    - PATH is rebuilt as Machine PATH + User PATH. Folders that were only
      added to this session (for example an activated Python venv) are kept
      at the end.
    - PSModulePath, USERNAME and PROCESSOR_ARCHITECTURE are left alone:
      they are set per process, and overwriting PSModulePath breaks module
      loading in PowerShell 7.

    Only variables defined in the registry are set. Variables deleted from
    the registry stay in this session until it is closed.

    .EXAMPLE
    > winget install SomeTool
    > refreshenv
    #>
    [CmdletBinding()]
    param ()

    $Skip = @('Path', 'PSModulePath', 'USERNAME', 'PROCESSOR_ARCHITECTURE')

    foreach ($Scope in 'Machine', 'User') {
        $Vars = [Environment]::GetEnvironmentVariables($Scope)
        foreach ($Name in $Vars.Keys) {
            if ($Skip -contains $Name) { continue }
            Set-Item -Path "Env:$Name" -Value $Vars[$Name]
        }
    }

    # PATH: registry order first, then any folders only this session had
    $RegistryPath = @(
        [Environment]::GetEnvironmentVariable('Path', 'Machine') -split ';'
        [Environment]::GetEnvironmentVariable('Path', 'User') -split ';'
    ) | Where-Object { $_ }
    $Seen = @{}
    $NewPath = foreach ($Dir in $RegistryPath) {
        $KeyName = $Dir.TrimEnd('\').ToLowerInvariant()
        if (-not $Seen.ContainsKey($KeyName)) { $Seen[$KeyName] = $true; $Dir }
    }
    $SessionOnly = foreach ($Dir in ($env:Path -split ';' | Where-Object { $_ })) {
        $KeyName = $Dir.TrimEnd('\').ToLowerInvariant()
        if (-not $Seen.ContainsKey($KeyName)) { $Seen[$KeyName] = $true; $Dir }
    }
    $env:Path = (@($NewPath) + @($SessionOnly)) -join ';'

    Write-Verbose "Environment reloaded from the registry."
}

Set-Alias -Name refreshenv -Value Update-SessionEnvironment
