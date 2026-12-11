function Restart-Services {
    <#
    .SYNOPSIS
        Quick command to restart services matching a named filter
    .DESCRIPTION
        Function to get all of the associated services matching a filter, and restart them
    .PARAMETER $Name
        Name (or Partial Name) of Services to Filter on
    .EXAMPLE
        > Restart-Services -Name VMware
    #>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$True,ValueFromPipeline=$True)]
        [string]
        $Name
    )

    begin {
        $Principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
        if (-not $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
            Throw "Restart-Services requires an elevated (Administrator) PowerShell session."
        }

        Write-Verbose "Collecting a list of Running Services, that match the $Name filter..."
        $Services = Get-Service -DisplayName *$Name* | Where-Object { $_.Status -eq "Running" }
        if (-not $Services) {
            Throw "Unable to find any matching services!!!"
        }
    }

    process {
        ForEach ($Service in $Services) {
            Write-Verbose "Restarting $($Service.Name)..."
            Restart-Service -Name $Service.Name
        }
    }

    end {
        Write-Verbose "Cleaning up used variables..."
        Remove-Variable -Name Name -ErrorAction SilentlyContinue
    }
}