function New-BroomBundle {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$SourceRoot,
        [Parameter(Mandatory)][string]$OutputPath
    )

    $Root = (Resolve-Path -LiteralPath $SourceRoot).Path
    $ScriptPath = Join-Path $Root 'Broom.ps1'
    $ModulesPath = Join-Path $Root 'Modules'

    if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
        throw "Не найден исходный скрипт: $ScriptPath"
    }
    if (-not (Test-Path -LiteralPath $ModulesPath -PathType Container)) {
        throw "Не найден каталог модулей: $ModulesPath"
    }

    $ModuleNames = @(
        'Broom.Core.psm1'
        'Broom.Config.psm1'
        'Broom.UI.psm1'
        'Broom.Cleanup.psm1'
        'Broom.App.psm1'
    )

    $MainLines = @(Get-Content -LiteralPath $ScriptPath -Encoding UTF8)
    $StartIndex = -1
    $LastImportIndex = -1
    for ($i = 0; $i -lt $MainLines.Count; $i++) {
        if ($StartIndex -lt 0 -and $MainLines[$i] -match '^\$ModulesPath\s*=\s*Join-Path') {
            $StartIndex = $i
        }
        if ($MainLines[$i] -match '^Import-Module \(Join-Path \$ModulesPath') {
            $LastImportIndex = $i
        }
    }
    if ($StartIndex -lt 0 -or $LastImportIndex -lt $StartIndex) {
        throw "Не найдена точка подключения модулей в $ScriptPath"
    }

    $Builder = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $StartIndex; $i++) {
        $Builder.Add($MainLines[$i])
    }
    $Builder.Add('$ScriptDirectory = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) }')
    $Builder.Add('')

    foreach ($Name in $ModuleNames) {
        $ModuleFile = Join-Path $ModulesPath $Name
        if (-not (Test-Path -LiteralPath $ModuleFile -PathType Leaf)) {
            throw "Не найден модуль: $ModuleFile"
        }
        $Builder.Add("#region $Name")
        $SkipExport = $false
        foreach ($Line in @(Get-Content -LiteralPath $ModuleFile -Encoding UTF8)) {
            if ($Line -match '^Export-ModuleMember\b') {
                $SkipExport = $true
                continue
            }
            if ($SkipExport) {
                if ($Line -match '^\s*\)\s*$') { $SkipExport = $false }
                continue
            }
            if ($Line -match '^\[Diagnostics\.CodeAnalysis\.SuppressMessageAttribute') { continue }
            if ($Line -match '^param\(\)\s*$') { continue }
            if ($Line -match '^Import-Module \(Join-Path \$PSScriptRoot') { continue }
            $Builder.Add($Line.Replace('Split-Path -Path $PSScriptRoot -Parent', '$ScriptDirectory'))
        }
        $Builder.Add("#endregion $Name")
        $Builder.Add('')
    }

    for ($i = $LastImportIndex + 1; $i -lt $MainLines.Count; $i++) {
        $Builder.Add($MainLines[$i].Replace('$PSScriptRoot', '$ScriptDirectory'))
    }

    $OutputDirectory = Split-Path -Path $OutputPath -Parent
    if ($OutputDirectory -and -not (Test-Path -LiteralPath $OutputDirectory -PathType Container)) {
        New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    }
    if (-not $PSCmdlet.ShouldProcess($OutputPath, 'Записать объединённый скрипт')) { return }
    $Encoding = New-Object System.Text.UTF8Encoding -ArgumentList $true
    [System.IO.File]::WriteAllText($OutputPath, ($Builder -join "`n") + "`n", $Encoding)
    return $OutputPath
}
