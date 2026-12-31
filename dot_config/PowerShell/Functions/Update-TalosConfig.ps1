function Update-TalosConfig {
    <#
    .SYNOPSIS
    Rebuild the merged talosconfig from per-environment files.

    .DESCRIPTION
    talosctl reads only one config file (TALOSCONFIG does not accept a list
    the way KUBECONFIG does). This function merges every *.yaml file in the
    Talos directory into a single working config, so all environments are
    available to "talosctl config context <name>".

    The merged file is rebuilt only when it is missing or older than one of
    the source files, unless -Force is given. The current context is kept.

    .PARAMETER Path
    Directory holding the per-environment *.yaml files. Default: ~\.talos

    .PARAMETER Force
    Rebuild even if no source file has changed.

    .EXAMPLE
    Update-TalosConfig -Force
    #>
    [CmdletBinding()]
    param(
        [string]$Path = (Join-Path $HOME '.talos'),
        [switch]$Force
    )

    if (-not (Get-Command talosctl -ErrorAction SilentlyContinue)) { return }

    $Config  = Join-Path $Path 'config'
    $Sources = @(Get-ChildItem -Path (Join-Path $Path '*.yaml') -File -ErrorAction SilentlyContinue | Sort-Object Name)
    if ($Sources.Count -eq 0) { return }

    if (-not $Force -and (Test-Path $Config)) {
        $Built = (Get-Item $Config).LastWriteTime
        if (-not ($Sources | Where-Object { $_.LastWriteTime -gt $Built })) { return }
    }

    # Remember the current context so a rebuild does not switch environments
    $Current = $null
    if (Test-Path $Config) {
        $Match = Select-String -Path $Config -Pattern '^context:\s*(\S+)' | Select-Object -First 1
        if ($Match) { $Current = $Match.Matches[0].Groups[1].Value }
    }

    $Temp = "$Config.tmp"
    Remove-Item $Temp -Force -ErrorAction SilentlyContinue
    foreach ($Source in $Sources) {
        talosctl --talosconfig $Temp config merge $Source.FullName | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Update-TalosConfig: failed to merge $($Source.Name)"
        }
    }
    if (-not (Test-Path $Temp)) { return }

    if ($Current) {
        talosctl --talosconfig $Temp config context $Current 2>$null | Out-Null
    }
    Move-Item -Path $Temp -Destination $Config -Force
    Write-Verbose "Update-TalosConfig: merged $($Sources.Count) file(s) into $Config"
}
