$script:DefaultConfigPath = Join-Path (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom') 'broom.config.json'
$script:DefaultTemplateConfigPath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'

Import-Module (Join-Path $PSScriptRoot 'Broom.Core.psm1') -ErrorAction Stop

Function Test-BroomStringArray {
    param(
        [Parameter(Mandatory)][AllowNull()][AllowEmptyCollection()]$Value,
        [Parameter(Mandatory)][string]$Label,
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[string]]$Errors,
        [switch]$AllowEmpty,
        [switch]$DriveLetters
    )
    if ($null -eq $Value -or $Value -isnot [System.Array]) {
        $Errors.Add("$Label`: ожидается массив строк.")
        return
    }
    if (-not $AllowEmpty -and $Value.Count -lt 1) {
        $Errors.Add("$Label`: массив не должен быть пустым.")
        return
    }
    for ($Index = 0; $Index -lt $Value.Count; $Index++) {
        $Item = $Value[$Index]
        if ($Item -isnot [string] -or -not $Item.Trim()) {
            $Errors.Add("$Label`[$Index]: ожидается непустая строка.")
            continue
        }
        if ($DriveLetters -and $Item -notmatch '^[A-Za-z]:$') {
            $Errors.Add("$Label`[$Index]: '$Item' не является буквой диска (формат C:).")
        }
    }
}

Function Test-BroomPathPattern {
    param([string]$Path)
    if (-not $Path) { return $false }
    $CheckPath = $Path
    if ($CheckPath.EndsWith('\*')) {
        $CheckPath = $CheckPath.Substring(0, $CheckPath.Length - 2)
    }
    if (-not $CheckPath) { return $false }
    return (Test-Path -Path $CheckPath -ErrorAction SilentlyContinue)
}

Function Read-BroomConfig {
    param([string]$Path = $script:DefaultConfigPath)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Файл конфига не найден: $Path"
    }
    $Raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    if ($null -eq $Raw -or -not $Raw.Trim()) {
        throw "Файл конфига пуст: $Path"
    }
    return ($Raw | ConvertFrom-Json)
}

Function Write-BroomConfig {
    param(
        [Parameter(Mandatory)]$Config,
        [string]$Path = $script:DefaultConfigPath
    )
    $Dir = Split-Path -Path $Path -Parent
    if ($Dir -and -not (Test-Path -LiteralPath $Dir)) {
        New-Item -Path $Dir -ItemType Directory -Force | Out-Null
    }
    $Json = $Config | ConvertTo-Json -Depth 10
    Set-Content -LiteralPath $Path -Value $Json -Encoding UTF8
}

Function New-BroomConfig {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Создание файла конфига по явному запросу; удаления данных нет')]
    param([string]$Path = $script:DefaultConfigPath)
    $Config = [pscustomobject][ordered]@{
        version       = 1
        scannedAt     = $null
        knownBrowsers = [pscustomobject]@{}
        targets       = @()
    }
    Write-BroomConfig -Config $Config -Path $Path
    return $Config
}

Function Initialize-BroomConfig {
    param(
        [string]$ConfigPath = $script:DefaultConfigPath,
        [string]$TemplatePath = $script:DefaultTemplateConfigPath
    )
    $State = [pscustomobject]@{
        Config       = $null
        Created      = $false
        EmptyCreated = $false
        FromTemplate = $false
        Error        = $null
    }
    if (Test-Path -LiteralPath $ConfigPath -PathType Leaf) {
        try { $State.Config = Read-BroomConfig -Path $ConfigPath }
        catch { $State.Error = $_.Exception.Message }
        return $State
    }
    if (Test-Path -LiteralPath $TemplatePath -PathType Leaf) {
        try {
            $State.Config = Read-BroomConfig -Path $TemplatePath
            Write-BroomConfig -Config $State.Config -Path $ConfigPath
            $State.Created = $true
            $State.FromTemplate = $true
        }
        catch { $State.Error = $_.Exception.Message }
        return $State
    }
    try {
        $State.Config = New-BroomConfig -Path $ConfigPath
        $State.Created = $true
        $State.EmptyCreated = $true
    }
    catch { $State.Error = $_.Exception.Message }
    return $State
}

Function Test-BroomBrowserDefinition {
    param(
        [Parameter(Mandatory)][AllowNull()]$Config,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[string]]$Errors
    )
    if ($Config -isnot [System.Management.Automation.PSCustomObject]) {
        $Errors.Add("knownBrowsers['$Name']: должно быть объектом.")
        return
    }
    foreach ($Key in $Config.PSObject.Properties.Name) {
        if ($Key -notin @('installPaths', 'cachePaths')) {
            $Errors.Add("knownBrowsers['$Name']: ключ '$Key' не разрешён.")
        }
    }
    if (-not (Test-BroomProperty $Config 'installPaths')) {
        $Errors.Add("knownBrowsers['$Name']: отсутствует 'installPaths'.")
    } else {
        Test-BroomStringArray -Value $Config.installPaths -Label "knownBrowsers['$Name'].installPaths" -Errors $Errors -AllowEmpty
    }
    if (-not (Test-BroomProperty $Config 'cachePaths')) {
        $Errors.Add("knownBrowsers['$Name']: отсутствует 'cachePaths'.")
    } else {
        Test-BroomStringArray -Value $Config.cachePaths -Label "knownBrowsers['$Name'].cachePaths" -Errors $Errors
    }
}

Function Test-BroomTarget {
    param(
        [Parameter(Mandatory)][AllowNull()]$Target,
        [Parameter(Mandatory)][int]$Index,
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.HashSet[string]]$Seen,
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[string]]$Errors
    )
    $Label = "targets[$Index]"
    if ($Target -isnot [System.Management.Automation.PSCustomObject]) {
        $Errors.Add("$Label`: должно быть объектом.")
        return
    }
    foreach ($Key in $Target.PSObject.Properties.Name) {
        if ($Key -notin @('id', 'group', 'kind', 'name', 'enabled', 'custom', 'paths', 'drives')) {
            $Errors.Add("$Label`: ключ '$Key' не разрешён.")
        }
    }
    foreach ($Required in @('id', 'group', 'kind', 'name', 'enabled', 'custom')) {
        if (-not (Test-BroomProperty $Target $Required)) {
            $Errors.Add("$Label`: отсутствует '$Required'.")
        }
    }
    if (-not (Test-BroomProperty $Target 'id') -or $Target.id -isnot [string] -or -not $Target.id.Trim()) {
        $Errors.Add("$Label`.id: обязательная непустая строка.")
    } elseif (-not $Seen.Add([string]$Target.id)) {
        $Errors.Add("$Label`.id: дубликат '$($Target.id)'.")
    }
    if (Test-BroomProperty $Target 'group') {
        if ($Target.group -isnot [string] -or $Target.group -notin @('browsers', 'temp', 'recyclebin', 'custom')) {
            $Errors.Add("$Label`.group: недопустимое значение '$($Target.group)'.")
        }
    }
    if (Test-BroomProperty $Target 'kind') {
        if ($Target.kind -isnot [string] -or $Target.kind -notin @('browser', 'folder', 'recyclebin')) {
            $Errors.Add("$Label`.kind: недопустимое значение '$($Target.kind)'.")
        }
    }
    if (Test-BroomProperty $Target 'name') {
        if ($Target.name -isnot [string] -or -not $Target.name.Trim()) {
            $Errors.Add("$Label`.name: обязательная непустая строка.")
        }
    }
    if (Test-BroomProperty $Target 'enabled') {
        if ($Target.enabled -isnot [bool]) {
            $Errors.Add("$Label`.enabled: должно быть true/false.")
        }
    }
    if (Test-BroomProperty $Target 'custom') {
        if ($Target.custom -isnot [bool]) {
            $Errors.Add("$Label`.custom: должно быть true/false.")
        }
    }
    $Kind = $null
    if (Test-BroomProperty $Target 'kind') { $Kind = [string]$Target.kind }
    if (Test-BroomProperty $Target 'group') {
        $Group = [string]$Target.group
        if ($Kind -eq 'browser' -and $Group -ne 'browsers') {
            $Errors.Add("$Label`: kind 'browser' требует group 'browsers'.")
        }
        if ($Kind -eq 'folder' -and $Group -notin @('temp', 'custom')) {
            $Errors.Add("$Label`: kind 'folder' требует group 'temp' или 'custom'.")
        }
        if ($Kind -eq 'recyclebin' -and $Group -ne 'recyclebin') {
            $Errors.Add("$Label`: kind 'recyclebin' требует group 'recyclebin'.")
        }
    }
    if ($Kind -in @('browser', 'folder')) {
        if (-not (Test-BroomProperty $Target 'paths')) {
            $Errors.Add("$Label`: kind '$Kind' требует 'paths'.")
        } else {
            Test-BroomStringArray -Value $Target.paths -Label "$Label`.paths" -Errors $Errors
        }
        if (Test-BroomProperty $Target 'drives') {
            $Errors.Add("$Label`: kind '$Kind' не допускает 'drives'.")
        }
    } elseif ($Kind -eq 'recyclebin') {
        if (-not (Test-BroomProperty $Target 'drives')) {
            $Errors.Add("$Label`: kind 'recyclebin' требует 'drives'.")
        } else {
            Test-BroomStringArray -Value $Target.drives -Label "$Label`.drives" -Errors $Errors -AllowEmpty -DriveLetters
        }
        if (Test-BroomProperty $Target 'paths') {
            $Errors.Add("$Label`: kind 'recyclebin' не допускает 'paths'.")
        }
    }
}

Function Test-BroomConfig {
    param([Parameter(Mandatory)][string]$Path)
    $Errors = [System.Collections.Generic.List[string]]::new()
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        $Errors.Add("Файл конфига не найден: $Path")
        return [pscustomobject]@{ IsValid = $false; Errors = @($Errors) }
    }
    $Config = $null
    try { $Config = Read-BroomConfig -Path $Path }
    catch {
        $Errors.Add("Не удалось прочитать JSON: $($_.Exception.Message)")
        return [pscustomobject]@{ IsValid = $false; Errors = @($Errors) }
    }
    if ($Config -isnot [System.Management.Automation.PSCustomObject]) {
        $Errors.Add('Корень конфига должен быть объектом JSON.')
        return [pscustomobject]@{ IsValid = $false; Errors = @($Errors) }
    }
    foreach ($Key in $Config.PSObject.Properties.Name) {
        if ($Key -notin @('version', 'scannedAt', 'knownBrowsers', 'targets')) {
            $Errors.Add("Корневой ключ '$Key' не разрешён.")
        }
    }
    if (-not (Test-BroomProperty $Config 'version')) {
        $Errors.Add('Отсутствует обязательный ключ "version".')
    } else {
        if ($Config.version -isnot [int] -and $Config.version -isnot [long]) {
            $Errors.Add('"version" должно быть целым числом.')
        } elseif ($Config.version -ne 1) {
            $Errors.Add('"version" должна быть 1.')
        }
    }
    if (Test-BroomProperty $Config 'scannedAt') {
        if ($null -ne $Config.scannedAt -and $Config.scannedAt -isnot [string] -and $Config.scannedAt -isnot [datetime]) {
            $Errors.Add('"scannedAt" должно быть строкой или null.')
        }
    }
    if (-not (Test-BroomProperty $Config 'knownBrowsers')) {
        $Errors.Add('Отсутствует обязательный ключ "knownBrowsers".')
    } else {
        if ($Config.knownBrowsers -isnot [System.Management.Automation.PSCustomObject]) {
            $Errors.Add('"knownBrowsers" должен быть объектом.')
        } else {
            foreach ($BrowserProperty in $Config.knownBrowsers.PSObject.Properties) {
                Test-BroomBrowserDefinition -Config ($Config.knownBrowsers.($BrowserProperty.Name)) -Name $BrowserProperty.Name -Errors $Errors
            }
        }
    }
    if (-not (Test-BroomProperty $Config 'targets')) {
        $Errors.Add('Отсутствует обязательный ключ "targets".')
    } else {
        if ($Config.targets -isnot [System.Array]) {
            $Errors.Add('"targets" должен быть массивом.')
        } else {
            $Seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
            for ($Index = 0; $Index -lt $Config.targets.Count; $Index++) {
                Test-BroomTarget -Target $Config.targets[$Index] -Index $Index -Seen $Seen -Errors $Errors
            }
        }
    }
    return [pscustomobject]@{ IsValid = ($Errors.Count -eq 0); Errors = @($Errors) }
}

Function ConvertTo-TargetId {
    param([Parameter(Mandatory)][string]$Prefix, [Parameter(Mandatory)][string]$Name)
    $Normalized = ($Name.ToLowerInvariant() -replace '[^\w]+', '-').Trim('-')
    if (-not $Normalized) { $Normalized = 'item' }
    return "$Prefix`:$Normalized"
}

Function Find-InstalledBrowserTarget {
    param(
        [Parameter(Mandatory)]$KnownBrowsers,
        [string[]]$Profiles,
        [hashtable]$EnabledById = @{},
        [string]$UsersRoot = 'C:\Users'
    )
    $Result = [System.Collections.Generic.List[object]]::new()
    if ($null -eq $KnownBrowsers) { return @($Result) }
    foreach ($BrowserProperty in $KnownBrowsers.PSObject.Properties) {
        $Name = $BrowserProperty.Name
        $Definition = $BrowserProperty.Value
        if (-not (Test-BroomProperty $Definition 'cachePaths')) { continue }
        $AllPaths = [System.Collections.Generic.List[string]]::new()
        foreach ($ProfileName in $Profiles) {
            if (-not $ProfileName) { continue }
            $UserRoot = Join-Path $UsersRoot $ProfileName
            foreach ($Relative in @($Definition.cachePaths)) {
                if (-not $Relative) { continue }
                $Absolute = Join-Path $UserRoot $Relative
                if (Test-BroomPathPattern -Path $Absolute) {
                    if (-not $AllPaths.Contains($Absolute)) { $AllPaths.Add($Absolute) }
                }
            }
        }
        if ($AllPaths.Count -eq 0) { continue }
        $Id = ConvertTo-TargetId -Prefix 'browser' -Name $Name
        $Enabled = $true
        if ($EnabledById.ContainsKey($Id)) { $Enabled = [bool]$EnabledById[$Id] }
        $Result.Add([pscustomobject][ordered]@{
            id      = $Id
            group   = 'browsers'
            kind    = 'browser'
            name    = $Name
            enabled = $Enabled
            custom  = $false
            paths   = @($AllPaths)
        })
    }
    return @($Result)
}

Function Get-TempTarget {
    param(
        [string[]]$Profiles,
        [hashtable]$EnabledById = @{},
        [string]$UsersRoot = 'C:\Users'
    )
    $SystemPaths = [System.Collections.Generic.List[string]]::new()
    $SystemTemp = Join-Path $env:SystemRoot 'Temp\*'
    if (Test-BroomPathPattern -Path $SystemTemp) { $SystemPaths.Add($SystemTemp) }
    $CTemp = 'C:\Temp\*'
    if (Test-BroomPathPattern -Path $CTemp) { $SystemPaths.Add($CTemp) }

    $UserPaths = [System.Collections.Generic.List[string]]::new()
    foreach ($ProfileName in $Profiles) {
        if (-not $ProfileName) { continue }
        $UserRoot = Join-Path $UsersRoot $ProfileName
        $Temp = Join-Path $UserRoot 'AppData\Local\Temp\*'
        if (Test-BroomPathPattern -Path $Temp) { $UserPaths.Add($Temp) }
        $AppCache = Join-Path $UserRoot 'AppData\Local\Microsoft\Windows\AppCache\*'
        if (Test-BroomPathPattern -Path $AppCache) { $UserPaths.Add($AppCache) }
    }

    $Targets = [System.Collections.Generic.List[object]]::new()
    if ($SystemPaths.Count -gt 0) {
        $Id = 'temp:system'
        $Enabled = $true
        if ($EnabledById.ContainsKey($Id)) { $Enabled = [bool]$EnabledById[$Id] }
        $Targets.Add([pscustomobject][ordered]@{
            id      = $Id
            group   = 'temp'
            kind    = 'folder'
            name    = 'Системный Temp'
            enabled = $Enabled
            custom  = $false
            paths   = @($SystemPaths)
        })
    }
    if ($UserPaths.Count -gt 0) {
        $Id = 'temp:user'
        $Enabled = $true
        if ($EnabledById.ContainsKey($Id)) { $Enabled = [bool]$EnabledById[$Id] }
        $Targets.Add([pscustomobject][ordered]@{
            id      = $Id
            group   = 'temp'
            kind    = 'folder'
            name    = 'Temp пользователей'
            enabled = $Enabled
            custom  = $false
            paths   = @($UserPaths)
        })
    }
    return @($Targets)
}

Function Get-RecycleBinTarget {
    param([hashtable]$EnabledById = @{})
    $Drives = @()
    try {
        $Drives = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ErrorAction Stop |
            ForEach-Object { [string]$_.DeviceID })
    }
    catch { $Drives = @() }
    $Enabled = $true
    if ($EnabledById.ContainsKey('recyclebin')) { $Enabled = [bool]$EnabledById['recyclebin'] }
    return [pscustomobject][ordered]@{
        id      = 'recyclebin'
        group   = 'recyclebin'
        kind    = 'recyclebin'
        name    = 'Корзина'
        enabled = $Enabled
        custom  = $false
        drives  = @($Drives)
    }
}

Function Get-BroomTarget {
    param(
        [Parameter(Mandatory)]$Config,
        [string[]]$Profiles,
        [object[]]$PreviousTargets = @(),
        [string]$UsersRoot = 'C:\Users'
    )
    $EnabledById = @{}
    foreach ($Target in @($PreviousTargets)) {
        if ($Target -and (Test-BroomProperty $Target 'id') -and (Test-BroomProperty $Target 'enabled')) {
            $EnabledById[[string]$Target.id] = [bool]$Target.enabled
        }
    }
    $Targets = [System.Collections.Generic.List[object]]::new()
    $Seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($Target in @($PreviousTargets)) {
        if ($null -eq $Target) { continue }
        if ((Test-BroomProperty $Target 'custom') -and $Target.custom -eq $true -and (Test-BroomProperty $Target 'id')) {
            if ($Seen.Add([string]$Target.id)) { $Targets.Add($Target) }
        }
    }
    foreach ($Target in @(Find-InstalledBrowserTarget -KnownBrowsers $Config.knownBrowsers -Profiles $Profiles -EnabledById $EnabledById -UsersRoot $UsersRoot)) {
        if ($Seen.Add([string]$Target.id)) { $Targets.Add($Target) }
    }
    foreach ($Target in @(Get-TempTarget -Profiles $Profiles -EnabledById $EnabledById -UsersRoot $UsersRoot)) {
        if ($Seen.Add([string]$Target.id)) { $Targets.Add($Target) }
    }
    foreach ($Target in @(Get-RecycleBinTarget -EnabledById $EnabledById)) {
        if ($Seen.Add([string]$Target.id)) { $Targets.Add($Target) }
    }
    return @($Targets)
}

Function Update-BroomTarget {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Изменяется только объект конфига в памяти; файл сохраняет вызывающий код')]
    param(
        [Parameter(Mandatory)]$Config,
        [string[]]$Profiles,
        [string]$UsersRoot = 'C:\Users'
    )
    $Config.targets = @(Get-BroomTarget -Config $Config -Profiles $Profiles -PreviousTargets @($Config.targets) -UsersRoot $UsersRoot)
    $Config.scannedAt = (Get-Date).ToString('o')
}

Function Get-EnabledTarget {
    param([Parameter(Mandatory)]$Config, [string[]]$Groups = @())
    return @($Config.targets | Where-Object {
        $_.enabled -eq $true -and ($Groups.Count -eq 0 -or ($Groups -contains $_.group))
    })
}

Export-ModuleMember -Function @(
    'Test-BroomStringArray',
    'Test-BroomPathPattern',
    'Read-BroomConfig',
    'Write-BroomConfig',
    'New-BroomConfig',
    'Initialize-BroomConfig',
    'Test-BroomBrowserDefinition',
    'Test-BroomTarget',
    'Test-BroomConfig',
    'ConvertTo-TargetId',
    'Find-InstalledBrowserTarget',
    'Get-TempTarget',
    'Get-RecycleBinTarget',
    'Get-BroomTarget',
    'Update-BroomTarget',
    'Get-EnabledTarget'
)
