Import-Module (Join-Path $PSScriptRoot 'Broom.Core.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Broom.Config.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Broom.UI.psm1') -ErrorAction Stop

Function Remove-Target {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Path
    )
    $Items = @()
    if ([WildcardPattern]::ContainsWildcardCharacters($Path)) {
        $Items = @(Get-Item -Path $Path -Force -ErrorAction SilentlyContinue)
    } else {
        $Items = @(Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue)
    }
    foreach ($Item in $Items) {
        if (-not $PSCmdlet.ShouldProcess($Item.FullName, 'Delete')) { continue }
        try {
            Remove-Item -LiteralPath $Item.FullName -Recurse -Force -ErrorAction Stop
            $Context.DeleteCount++
        }
        catch {
            Write-LogLine -Context $Context -Message "$($Item.FullName): $($_.Exception.Message)"
        }
    }
}

Function Clear-Target {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]$Context,
        [string[]]$Groups
    )
    $Targets = @(Get-EnabledTarget -Config $Context.Config -Groups $Groups)
    foreach ($Target in $Targets) {
        if ($Target.kind -eq 'recyclebin') { continue }
        $Title = "Очистка: $($Target.name)"
        Show-Section -Title $Title -Underline ('-' * $Title.Length)
        foreach ($Path in @($Target.paths)) {
            if ($Path) { Remove-Target -Context $Context -Path $Path -WhatIf:$WhatIfPreference }
        }
    }
}

Function Clear-BrowserCache {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)]$Context)
    Clear-Target -Context $Context -Groups @('browsers') -WhatIf:$WhatIfPreference
}

Function Clear-TempContent {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)]$Context)
    Clear-Target -Context $Context -Groups @('temp') -WhatIf:$WhatIfPreference
}

Function Clear-CustomContent {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)]$Context)
    Clear-Target -Context $Context -Groups @('custom') -WhatIf:$WhatIfPreference
}

Function Clear-RecycleBinContent {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)]$Context)
    $Targets = @(Get-EnabledTarget -Config $Context.Config -Groups @('recyclebin'))
    foreach ($Target in $Targets) {
        $Drives = @($Target.drives)
        if ($Drives.Count -eq 0) {
            try {
                $Drives = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ErrorAction Stop |
                    ForEach-Object { [string]$_.DeviceID })
            }
            catch { $Drives = @() }
        }
        foreach ($Drive in $Drives) {
            if ($Drive -notmatch '^[A-Za-z]:$') {
                Write-LogLine -Context $Context -Message "Корзина: некорректная буква диска '$Drive'"
                continue
            }
            if ($PSCmdlet.ShouldProcess("$Drive Корзина", 'Очистить')) {
                try {
                    Clear-RecycleBin -DriveLetter $Drive.Substring(0, 1) -Force -ErrorAction Stop
                }
                catch {
                    Write-LogLine -Context $Context -Message "Корзина $($Drive): $($_.Exception.Message)"
                }
            }
        }
    }
}

Export-ModuleMember -Function @(
    'Remove-Target',
    'Clear-Target',
    'Clear-BrowserCache',
    'Clear-TempContent',
    'Clear-CustomContent',
    'Clear-RecycleBinContent'
)
