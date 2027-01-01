Function Restart-Bluetooth {
    <#
    .SYNOPSIS
    Quick command to restart Bluetooth services
    .DESCRIPTION
    Function to get all of the associated Bluetooth services, and restart them.
    The Bluetooth Support Service (bthserv) is skipped.

    Restarting services needs administrator rights:
    - already elevated: restarts the services directly
    - Windows 11: uses the built-in sudo
    - Windows 10: uses gsudo
    All services are restarted in one elevated call, so there is only one
    prompt.
    .EXAMPLE
    > Restart-Bluetooth
    #>

    [CmdletBinding()]
    Param ()

    $Services = @(Get-Service -DisplayName *Bluetooth* |
        Where-Object { $_.Name -ne "bthserv" } |
        Select-Object -ExpandProperty Name)

    if ($Services.Count -eq 0) {
        Write-Warning "No Bluetooth services found."
        return
    }
    Write-Verbose "Restarting: $($Services -join ', ')"

    $IsElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)

    if ($IsElevated) {
        Restart-Service -Name $Services
        return
    }

    # Built-in sudo (Windows 11) runs programs, not cmdlets, so run one
    # PowerShell process that restarts every service. Use the same PowerShell
    # as the current session (Windows PowerShell or pwsh).
    $Shell   = (Get-Process -Id $PID).Path
    $Names   = ($Services | ForEach-Object { "'$_'" }) -join ','
    $Command = "Restart-Service -Name $Names"

    $BuiltinSudo = Join-Path $env:SystemRoot "System32\sudo.exe"
    if (Test-Path $BuiltinSudo) {
        & $BuiltinSudo $Shell -NoProfile -Command $Command
    } elseif (Get-Command gsudo -ErrorAction SilentlyContinue) {
        gsudo $Shell -NoProfile -Command $Command
    } else {
        Write-Warning "No sudo available. Run this from an elevated PowerShell."
    }
}
