<#PSScriptInfo

.VERSION 0.29.4

.GUID 1b158786-70ac-433f-b3f3-87b9e1baac75

.AUTHOR An.St.

.COPYRIGHT © Starinin Andrey (AnSt), 2017; © Автономное учреждение Воронежской области 'Многофункциональный центр предоставления государственных и муниципальных услуг', 2017

.LICENSE MIT License

.LICENSEURI https://github.com/anst-foto/Broom/blob/master/LICENSE

.PROJECTURI https://github.com/anst-foto/Broom

.RELEASENOTES
Текущая разработка (после 0.29.4): цели очистки хранятся в broom.config.json,
        список браузеров берётся из конфига, сканирование установленных браузеров
        и Temp-папок, режимы -Configure/-Rescan/-ValidateConfig.
v0.29.4:  Коды возврата, проверка прав администратора, обработка ошибок без потери
          информации, очистка Корзины через Clear-RecycleBin, локальные диски через CIM,
          актуальные пути кэшей браузеров, единый разбор списка пользователей.
v0.29.3_update_4:  Добавление очистки браузеров Edge, Edge SxS. Очистка логов Windows (удалено в 0.29.4).
v0.29.3_update_3:  Добавление очистки vivaldi
v0.29.3_update_2:  Добавил пару временных папок и логи
v0.29.3_update_1:  Добавление очистки Cent Browser

    Основной код:
v0.29.3:  Добавление функций вывода сообщений
v0.28.1:  Удаление внешнего модуля (Broom_Module.psm1), корректировка меню
v0.27.1:  Добавление очистки папки "Загрузки" (удалено в 0.29.4)
v0.26.1:  Изменения в очистке кэша браузеров
v0.25.1:  Отказ от логгирования
v0.25:    Добавление обработки ошибок (Try/Catch; блоки Finally в коде отсутствуют)
v0.24:    Добавление выбора способа вывода информации: на экран или в файл
v0.23:    Отказ от модульной структуры (из-за проблем с запуском EXE-файла)
v0.22:    Изменение выводимой информации
v0.21:    Перенос функций во внешний модуль (Broom_Module.psm1)
v0.20:    Отказ от alias cmdlet
v0.19:    Изменение выводимой информации
v0.18:    Добавлено логирование сообщений в файл
v0.17:    Компиляция в EXE-файл PS2EXE-GUI v0.5.0.6 by Ingo Karstein, reworked and GUI support by Markus Scholtes
v0.16:    Добавление PSScriptInfo
v0.15:    Переработана выводимая информация для пользователя
v0.14:    Переработка алгоритма удаления Корзины
v0.13:    Переименование проекта, изменение иконки
v0.12:    Добавление информации о лицензии (MIT License)
v0.11:    Очистка Корзины на старых системах
v0.10:    Добавление меню режимов очистки
v0.9:     Добавление удаления файла со списком пользователей
v0.8:     Переделана функция по очистке Корзины
v0.7:     Добавлена очистка Яндекс.Браузер, Opera
v0.6:     Предупреждение о закрытие браузеров
v0.5:     Использование функций
v0.4:     Очистка Корзины на старых системах
v0.3:     Ожидание нажатия пользователя
v0.2:     Очистка временных файлов пользователя
v0.1:     Создание скрипта

#>

<#
.SYNOPSIS
 Очистка кэша браузеров и Корзины, удаление временных файлов.

.DESCRIPTION
 Скрипт очищает кэши браузеров и другие цели очистки, перечисленные в конфиге
 (%LOCALAPPDATA%\Broom\broom.config.json), очищает Корзину Windows и удаляет временные
 файлы. Список известных браузеров и пути кэша берутся только из конфига.
 При первом запуске рабочий конфиг создаётся из шаблона broom.config.json рядом
 со скриптом; если шаблона нет, создаётся пустой конфиг и выводится сообщение.
 Требуется запуск от имени администратора для очистки.
 Неудачные удаления не прерывают работу: они попадают в журнал ошибок и итоговую сводку.

.PARAMETER Mode
 Режим очистки без интерактивного меню:
 1 — только кэши браузеров;
 2 — только Корзина и временные файлы;
 3 — полная очистка.
 Если параметр не задан, показывается меню.

.PARAMETER LogPath
 Путь к журналу ошибок. По умолчанию %LOCALAPPDATA%\Broom\broom.log.
 Пустая строка отключает запись журнала.

.PARAMETER About
 Показать сведения о программе, лицензии и первоисточниках и выйти.
 Права администратора не требуются.

.PARAMETER Configure
 Открыть меню настройки конфига (цели очистки, известные браузеры, пути) и выйти.
 Права администратора не требуются.

.PARAMETER Rescan
 Пересканировать установленные браузеры и Temp-папки по knownBrowsers из конфига,
 обновить автоцели (пользовательские цели сохраняются) и выйти.

.PARAMETER ValidateConfig
 Проверить конфиг на соответствие broom.config.schema.json и выйти.
 Код возврата 0 — конфиг корректен, 1 — есть ошибки.
 Права администратора не требуются.

.PARAMETER WhatIf
 Сухой прогон: показывает, что было бы удалено, ничего не удаляя.

.EXAMPLE
 .\Broom.ps1 -Mode 1 -WhatIf
 Показать, какие файлы кэша браузеров будут удалены, без удаления.

.EXAMPLE
 .\Broom.ps1 -Mode 3 -LogPath C:\Logs\broom.log
 Полная очистка с записью неудач в отдельный журнал.

.EXAMPLE
 .\Broom.ps1 -About
 Показать сведения о программе, лицензии и первоисточниках.

.EXAMPLE
 .\Broom.ps1 -Configure
 Настроить цели очистки и список известных браузеров.

.EXAMPLE
 .\Broom.ps1 -Rescan
 Пересканировать установленные браузеры и Temp-папки.

.EXAMPLE
 .\Broom.ps1 -ValidateConfig
 Проверить конфиг и выйти.

.NOTES
 Broom (Метла)
 Очистка кэша браузеров и Корзины, удаление временных файлов.
 MIT License.

 Конфиг: %LOCALAPPDATA%\Broom\broom.config.json
 Шаблон конфига: broom.config.json рядом со скриптом
 Схема конфига: broom.config.schema.json рядом со скриптом

 Первоначальный код: Lee Bhogal, Paradise Computing Ltd, 2014 - https://github.com/lemtek/Powershell
 Обновления: Vlodko Dmitry (ZiTLi), 2020.
 Сборка EXE: модуль PS2EXE (Markus Scholtes) из PowerShell Gallery.

 Журнал ошибок по умолчанию: %LOCALAPPDATA%\Broom\broom.log
 Коды возврата: 0 - без ошибок, 2 - были неудачные удаления,
                1 - ошибка (нет прав, не удалось получить список пользователей,
                конфиг отсутствует/пуст/невалиден).
#>

[CmdletBinding(SupportsShouldProcess)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Интерактивное меню и отчёты для консоли')]
param(
    [ValidateSet(1, 2, 3)]
    [int]$Mode,
    [switch]$About,
    [switch]$Configure,
    [switch]$Rescan,
    [switch]$ValidateConfig,
    [string]$LogPath = (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom\broom.log')
)

$script:LogPath = $LogPath
$script:UsersRoot = 'C:\Users'
$script:Profiles = @()
$script:Config = $null
$script:ErrorLog = [System.Collections.Generic.List[string]]::new()
$script:DeleteCount = 0
$script:ConfigPath = Join-Path (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom') 'broom.config.json'
$script:TemplateConfigPath = Join-Path $PSScriptRoot 'broom.config.json'

#Requires -Version 5.1

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

Function Write-LogLine {
    param([string]$Message)
    $script:ErrorLog.Add($Message)
    Write-Verbose $Message
    if ($script:LogPath) {
        $Dir = Split-Path -Path $script:LogPath -Parent
        if ($Dir -and -not (Test-Path -LiteralPath $Dir)) {
            New-Item -Path $Dir -ItemType Directory -Force | Out-Null
        }
        Add-Content -LiteralPath $script:LogPath -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $Message" -Encoding UTF8
    }
}

Function Remove-Target {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)][string]$Path)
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
            $script:DeleteCount++
        }
        catch {
            Write-LogLine "$($Item.FullName): $($_.Exception.Message)"
        }
    }
}

Function Test-BroomProperty {
    param([Parameter(Mandatory)]$Object, [Parameter(Mandatory)][string]$Name)
    return ($null -ne $Object -and $Object.PSObject.Properties.Name -contains $Name)
}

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
    param([string]$Path = $script:ConfigPath)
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
        [string]$Path = $script:ConfigPath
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
    param([string]$Path = $script:ConfigPath)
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
        [string]$ConfigPath = $script:ConfigPath,
        [string]$TemplatePath = $script:TemplateConfigPath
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

Function Show-ConfigCheck {
    param([string]$Path = $script:ConfigPath)
    $Result = Test-BroomConfig -Path $Path
    if ($Result.IsValid) {
        Write-Host -ForegroundColor Green "Конфиг корректен: $Path"
        return $true
    }
    Write-Host -ForegroundColor Red "Конфиг содержит ошибки: $Path"
    $Index = 0
    foreach ($Err in $Result.Errors) {
        $Index++
        Write-Host -ForegroundColor Red "  $Index. $Err"
    }
    return $false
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
        [hashtable]$EnabledById = @{}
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
            $UserRoot = Join-Path $script:UsersRoot $ProfileName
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
    param([string[]]$Profiles, [hashtable]$EnabledById = @{})
    $SystemPaths = [System.Collections.Generic.List[string]]::new()
    $SystemTemp = Join-Path $env:SystemRoot 'Temp\*'
    if (Test-BroomPathPattern -Path $SystemTemp) { $SystemPaths.Add($SystemTemp) }
    $CTemp = 'C:\Temp\*'
    if (Test-BroomPathPattern -Path $CTemp) { $SystemPaths.Add($CTemp) }

    $UserPaths = [System.Collections.Generic.List[string]]::new()
    foreach ($ProfileName in $Profiles) {
        if (-not $ProfileName) { continue }
        $UserRoot = Join-Path $script:UsersRoot $ProfileName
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
        [object[]]$PreviousTargets = @()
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
    foreach ($Target in @(Find-InstalledBrowserTarget -KnownBrowsers $Config.knownBrowsers -Profiles $Profiles -EnabledById $EnabledById)) {
        if ($Seen.Add([string]$Target.id)) { $Targets.Add($Target) }
    }
    foreach ($Target in @(Get-TempTarget -Profiles $Profiles -EnabledById $EnabledById)) {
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
        [string[]]$Profiles
    )
    $Config.targets = @(Get-BroomTarget -Config $Config -Profiles $Profiles -PreviousTargets @($Config.targets))
    $Config.scannedAt = (Get-Date).ToString('o')
}

Function Get-EnabledTarget {
    param([Parameter(Mandatory)]$Config, [string[]]$Groups = @())
    return @($Config.targets | Where-Object {
        $_.enabled -eq $true -and ($Groups.Count -eq 0 -or ($Groups -contains $_.group))
    })
}

Function Get-UserProfile {
    $Profiles = @(Get-CimInstance -ClassName Win32_UserProfile -ErrorAction SilentlyContinue |
        Where-Object { $_.Special -eq $false -and $_.LocalPath } |
        ForEach-Object { Split-Path -Path ($_.LocalPath -replace '\\', '\\') -Leaf })
    return [pscustomobject]@{
        Names   = $Profiles
        Success = ($Profiles.Count -gt 0)
    }
}

Function Get-BroomProfile {
    $Info = Get-UserProfile
    if (-not $Info.Success) {
        Write-Host -ForegroundColor Red "Не удалось получить список пользователей."
        return $null
    }
    return @($Info.Names)
}

Function Test-Administrator {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

Function Show-About {
    Write-Host -ForegroundColor Yellow "*******************************************************"
    Write-Host -ForegroundColor Yellow "Broom (Метла) 0.29.4"
    Write-Host -ForegroundColor Yellow "Очистка кэша и Корзины, удаление временных файлов"
    Write-Host -ForegroundColor Yellow "(c) update by Vlodko Dmitry (ZiTLi). 2020"
    Write-Host -ForegroundColor Yellow "(c) Starinin Andrey (AnSt). 2017"
    Write-Host -ForegroundColor Yellow "(c) Автономное учреждение Воронежской области 'Многофункциональный центр предоставления государственных и муниципальных услуг'. 2017"
    Write-Host -ForegroundColor Yellow "MIT License"
    Write-Host -ForegroundColor Gray ""
    Write-Host -ForegroundColor Gray "GitHub - https://github.com/anst-foto/Broom"
    Write-Host -ForegroundColor Gray "PowerShellGallery - https://www.powershellgallery.com/packages/Broom"
    Write-Host -ForegroundColor Gray "Основано на коде - https://github.com/lemtek/Powershell (Lee Bhogal, Paradise Computing Ltd, 2014)"
    Write-Host -ForegroundColor Gray "Сборка EXE - модуль PS2EXE (Markus Scholtes)"
    Write-Host -ForegroundColor Gray "Журнал ошибок: $script:LogPath"
    Write-Host -ForegroundColor Gray "Конфиг: $script:ConfigPath"
    Write-Host -ForegroundColor Yellow "*******************************************************"
    Write-Host -ForegroundColor Gray "Подробности: Get-Help .\Broom.ps1 -Full"
}

Function Show-Warning {
    param([string[]]$Browsers = @())
    ""
    Write-Host -ForegroundColor Red "                    Закройте все браузеры!"
    ""
    if ($Browsers.Count -gt 0) {
        Write-Host -ForegroundColor Red ($Browsers -join '   ')
    }
    ""
    Write-Host -ForegroundColor Gray "*******************************************************"
}

Function Show-End {
    ""
    Write-Host -ForegroundColor Red "*******************************************************"
    Write-Host -ForegroundColor Red "Все задачи выполнены!"
    Write-Host -ForegroundColor Red "*******************************************************"
    ""
}

Function Show-Section {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string]$Underline,
        [System.ConsoleColor]$Color = 'Green'
    )
    Write-Host -ForegroundColor $Color $Title
    Write-Host -ForegroundColor $Color $Underline
    ""
}

Function Show-Summary {
    Write-Host -ForegroundColor Gray "Удалено объектов: $script:DeleteCount"
    $Count = $script:ErrorLog.Count
    if ($Count -gt 0) {
        Write-Host -ForegroundColor DarkYellow "Не удалось удалить объектов: $Count"
        $script:ErrorLog | Select-Object -First 20 | ForEach-Object { Write-Host -ForegroundColor DarkGray "  $_" }
        if ($Count -gt 20) { Write-Host -ForegroundColor DarkGray "  ... ещё $($Count - 20)" }
        if ($script:LogPath) { Write-Host -ForegroundColor DarkGray "Подробности: $script:LogPath" }
    }
}

Function Clear-Target {
    param([string[]]$Groups)
    $Targets = @(Get-EnabledTarget -Config $script:Config -Groups $Groups)
    foreach ($Target in $Targets) {
        if ($Target.kind -eq 'recyclebin') { continue }
        $Title = "Очистка: $($Target.name)"
        Show-Section -Title $Title -Underline ('-' * $Title.Length)
        foreach ($Path in @($Target.paths)) {
            if ($Path) { Remove-Target -Path $Path }
        }
    }
}

Function Clear-BrowserCache {
    Clear-Target -Groups @('browsers')
}

Function Clear-TempContent {
    Clear-Target -Groups @('temp')
}

Function Clear-RecycleBinContent {
    [CmdletBinding(SupportsShouldProcess)]
    param()
    $Targets = @(Get-EnabledTarget -Config $script:Config -Groups @('recyclebin'))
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
                Write-LogLine "Корзина: некорректная буква диска '$Drive'"
                continue
            }
            if ($PSCmdlet.ShouldProcess("$Drive Корзина", 'Очистить')) {
                try {
                    Clear-RecycleBin -DriveLetter $Drive.Substring(0, 1) -Force -ErrorAction Stop
                }
                catch {
                    Write-LogLine "Корзина $($Drive): $($_.Exception.Message)"
                }
            }
        }
    }
}

Function Invoke-BrowserCleanup {
    Show-Section -Title 'Выполняется скрипт по очистке кэша браузеров...' -Underline ('_' * 47) -Color DarkGreen
    Clear-BrowserCache
    Show-Summary
}

Function Invoke-TempCleanup {
    Show-Section -Title 'Выполняется скрипт по очистке Корзины и удалению временных файлов...' -Underline ('_' * 68) -Color DarkGreen
    Show-Section -Title 'Очистка Корзины и удаление временных файлов' -Underline ('-' * 43)
    Clear-RecycleBinContent
    Clear-TempContent
    Show-Summary
}

Function Invoke-FullCleanup {
    Show-Section -Title 'Выполняется скрипт по очистке кэша браузеров и Корзины, удалению временных файлов...' -Underline ('_' * 84) -Color DarkGreen
    Clear-BrowserCache
    Show-Section -Title 'Очистка Корзины и удаление временных файлов' -Underline ('-' * 43)
    Clear-RecycleBinContent
    Clear-TempContent
    Show-Summary
}

Function Invoke-CleanupMode {
    param(
        [Parameter(Mandatory)][ValidateSet(1, 2, 3)][int]$Mode
    )
    switch ($Mode) {
        1 { Invoke-BrowserCleanup }
        2 { Invoke-TempCleanup }
        3 { Invoke-FullCleanup }
    }
}

Function Get-MenuChoice {
    ""
    Write-Host -ForegroundColor Yellow "Выберите режим очистки:"
    Write-Host -ForegroundColor Yellow "1. Очистить только кэши браузеров"
    Write-Host -ForegroundColor Yellow "2. Очистить только Корзину и временные файлы (RecycleBin & Temp)"
    Write-Host -ForegroundColor Yellow "3. Очистить кэши браузеров и Корзину с временными файлами (RecycleBin & Temp)"
    Write-Host -ForegroundColor Yellow "4. Проверить конфиг"
    Write-Host -ForegroundColor Yellow "5. Выход"
    ""
    Write-Host -ForegroundColor Gray "*******************************************************"
    ""
    $Choice = Read-Host "Для продолжения введите номер"
    switch ($Choice) {
        1 { return 1 }
        2 { return 2 }
        3 { return 3 }
        4 { return 4 }
        5 {
            Write-Host -ForegroundColor Red "Выход..."
            return 0
        }
        Default {
            Write-Host -ForegroundColor Red "Не правильно выбран режим"
            return 0
        }
    }
}

Function Read-BroomList {
    param([string]$Prompt, [string[]]$Current = @())
    if (@($Current).Count -gt 0) {
        Write-Host -ForegroundColor DarkGray "Текущие значения: $($Current -join '; ')"
    }
    $Line = Read-Host $Prompt
    if ($null -eq $Line -or -not $Line.Trim()) { return @($Current) }
    return @($Line -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

Function Read-BroomDrive {
    param([string[]]$Current = @())
    if (@($Current).Count -gt 0) {
        Write-Host -ForegroundColor DarkGray "Текущие диски: $($Current -join ', ')"
    } else {
        Write-Host -ForegroundColor DarkGray "Сейчас: все локальные фиксированные диски."
    }
    Write-Host -ForegroundColor Gray "Подсказка: буквы через ';' или ',' (например C:;D:), 'all' — все фиксированные диски, Enter — оставить текущее."
    $Line = Read-Host "Диски Корзины"
    if ($null -eq $Line) { return @($Current) }
    $Trimmed = $Line.Trim()
    if (-not $Trimmed) { return @($Current) }
    if ($Trimmed -ieq 'all') { return @() }
    $Result = @()
    foreach ($Part in ($Trimmed -split '[;,\s]+')) {
        if (-not $Part) { continue }
        $Drive = $Part.Trim()
        if ($Drive.Length -eq 1 -and $Drive -match '^[A-Za-z]$') {
            $Drive = "$($Drive.ToUpperInvariant()):"
        } elseif ($Drive -notmatch '^[A-Za-z]:$') {
            Write-Host -ForegroundColor Red "Игнорирую некорректный диск: '$Part'"
            continue
        }
        $Result += $Drive.ToUpperInvariant()
    }
    return @($Result)
}

Function Select-BroomTarget {
    param([Parameter(Mandatory)]$Config, [switch]$CustomOnly)
    $Targets = @($Config.targets)
    if ($CustomOnly) { $Targets = @($Targets | Where-Object { $_.custom -eq $true }) }
    if ($Targets.Count -eq 0) {
        Write-Host -ForegroundColor Yellow "Цели не найдены."
        return $null
    }
    $Index = 0
    foreach ($Target in $Targets) {
        $Index++
        $State = 'выкл'
        if ($Target.enabled) { $State = 'вкл' }
        Write-Host ("{0}. [{1}] {2} — {3} ({4})" -f $Index, $State, $Target.name, $Target.kind, $Target.group)
    }
    $Choice = Read-Host "Выберите номер (0 — отмена)"
    if ($Choice -notmatch '^\d+$') { return $null }
    $Num = [int]$Choice
    if ($Num -lt 1 -or $Num -gt $Targets.Count) { return $null }
    return $Targets[$Num - 1]
}

Function Select-KnownBrowser {
    param([Parameter(Mandatory)]$Config)
    $Props = @($Config.knownBrowsers.PSObject.Properties)
    if ($Props.Count -eq 0) {
        Write-Host -ForegroundColor Yellow "В knownBrowsers нет ни одного браузера."
        return $null
    }
    $Index = 0
    foreach ($Prop in $Props) {
        $Index++
        Write-Host ("{0}. {1}" -f $Index, $Prop.Name)
    }
    $Choice = Read-Host "Выберите номер (0 — отмена)"
    if ($Choice -notmatch '^\d+$') { return $null }
    $Num = [int]$Choice
    if ($Num -lt 1 -or $Num -gt $Props.Count) { return $null }
    return [string]$Props[$Num - 1].Name
}

Function Show-BroomConfig {
    param([Parameter(Mandatory)]$Config)
    $BrowserCount = @($Config.knownBrowsers.PSObject.Properties).Count
    $TargetCount = @($Config.targets).Count
    $EnabledCount = @($Config.targets | Where-Object { $_.enabled -eq $true }).Count
    Write-Host -ForegroundColor Green "Конфигурация Broom"
    $ScannedAt = $Config.scannedAt
    if ($ScannedAt -is [datetime]) { $ScannedAt = $ScannedAt.ToString('o') }
    Write-Host ("Версия формата: {0}; сканировано: {1}; известных браузеров: {2}; целей: {3} (включено: {4})" -f $Config.version, $ScannedAt, $BrowserCount, $TargetCount, $EnabledCount)
    if ($BrowserCount -gt 0) {
        Write-Host ""
        Write-Host -ForegroundColor Yellow "Известные браузеры (knownBrowsers):"
        foreach ($Prop in $Config.knownBrowsers.PSObject.Properties) {
            $Installs = @($Prop.Value.installPaths) -join '; '
            $Caches = @($Prop.Value.cachePaths) -join '; '
            Write-Host "  $($Prop.Name)"
            Write-Host -ForegroundColor DarkGray "    installPaths: $Installs"
            Write-Host -ForegroundColor DarkGray "    cachePaths:   $Caches"
        }
    }
    if ($TargetCount -gt 0) {
        Write-Host ""
        Write-Host -ForegroundColor Yellow "Цели очистки (targets):"
        foreach ($Target in @($Config.targets)) {
            $State = 'выкл'
            if ($Target.enabled) { $State = 'вкл' }
            $Flag = ''
            if ($Target.custom) { $Flag = ' [пользовательская]' }
            Write-Host ("  [{0}] {1} — {2} ({3}/{4}){5}" -f $State, $Target.name, $Target.id, $Target.kind, $Target.group, $Flag)
            if ($Target.kind -eq 'recyclebin') {
                $Drives = @($Target.drives)
                if ($Drives.Count -eq 0) { $Drives = @('все фиксированные диски') }
                Write-Host -ForegroundColor DarkGray "    drives: $($Drives -join ', ')"
            } else {
                Write-Host -ForegroundColor DarkGray ("    paths: {0}" -f (@($Target.paths) -join '; '))
            }
        }
    }
}

Function Show-KnownBrowserMenu {
    param([Parameter(Mandatory)]$Config)
    while ($true) {
        ""
        Write-Host -ForegroundColor Yellow "Управление списком известных браузеров (knownBrowsers):"
        Write-Host "1. Показать список"
        Write-Host "2. Добавить браузер"
        Write-Host "3. Изменить браузер"
        Write-Host "4. Удалить браузер"
        Write-Host "0. Назад"
        $Choice = Read-Host "Выберите пункт"
        switch ($Choice) {
            '1' { Show-BroomConfig -Config $Config }
            '2' {
                $Name = Read-Host "Название браузера"
                if (-not $Name.Trim()) {
                    Write-Host -ForegroundColor Red "Название не может быть пустым."
                    break
                }
                if ($Config.knownBrowsers.PSObject.Properties.Name -contains $Name) {
                    Write-Host -ForegroundColor Red "Браузер '$Name' уже есть в списке."
                    break
                }
                $InstallPaths = @(Read-BroomList -Prompt "Места установки через ';' (можно оставить пустым)")
                $CachePaths = @(Read-BroomList -Prompt "Пути кэша через ';' относительно профиля пользователя (обязательно)")
                if ($CachePaths.Count -eq 0) {
                    Write-Host -ForegroundColor Red "Пути кэша не должны быть пустыми."
                    break
                }
                $Definition = [pscustomobject][ordered]@{
                    installPaths = @($InstallPaths)
                    cachePaths   = @($CachePaths)
                }
                $Config.knownBrowsers | Add-Member -NotePropertyName $Name -NotePropertyValue $Definition -Force
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Браузер '$Name' добавлен."
            }
            '3' {
                $Name = Select-KnownBrowser -Config $Config
                if (-not $Name) { break }
                $Current = $Config.knownBrowsers.($Name)
                $InstallPaths = @(Read-BroomList -Prompt "Места установки через ';' (Enter — без изменений)" -Current @($Current.installPaths))
                $CachePaths = @(Read-BroomList -Prompt "Пути кэша через ';' (Enter — без изменений)" -Current @($Current.cachePaths))
                if ($CachePaths.Count -eq 0) {
                    Write-Host -ForegroundColor Red "Пути кэша не должны быть пустыми."
                    break
                }
                $Current.installPaths = @($InstallPaths)
                $Current.cachePaths = @($CachePaths)
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Браузер '$Name' обновлён."
            }
            '4' {
                $Name = Select-KnownBrowser -Config $Config
                if (-not $Name) { break }
                $Config.knownBrowsers.PSObject.Properties.Remove($Name)
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Браузер '$Name' удалён. Пересканируйте цели (пункт 8), чтобы обновить targets."
            }
            '0' { return }
            Default { Write-Host -ForegroundColor Red "Неверный пункт меню." }
        }
    }
}

Function Show-ConfigureMenu {
    param([Parameter(Mandatory)]$Config)
    while ($true) {
        ""
        Write-Host -ForegroundColor Yellow "Настройка конфигурации Broom:"
        Write-Host "1. Показать конфиг"
        Write-Host "2. Включить/отключить цель"
        Write-Host "3. Изменить пути цели"
        Write-Host "4. Настроить диски Корзины"
        Write-Host "5. Добавить пользовательскую папку"
        Write-Host "6. Удалить пользовательскую цель"
        Write-Host "7. Управление известными браузерами"
        Write-Host "8. Пересканировать браузеры и Temp"
        Write-Host "9. Проверить конфиг"
        Write-Host "0. Сохранить и выйти"
        $Choice = Read-Host "Выберите пункт"
        switch ($Choice) {
            '1' { Show-BroomConfig -Config $Config }
            '2' {
                $Target = Select-BroomTarget -Config $Config
                if ($Target) {
                    $Target.enabled = -not $Target.enabled
                    Write-BroomConfig -Config $Config
                    $State = 'включена'
                    if (-not $Target.enabled) { $State = 'отключена' }
                    Write-Host -ForegroundColor Green "Цель '$($Target.name)' $State."
                }
            }
            '3' {
                $Target = Select-BroomTarget -Config $Config
                if (-not $Target) { break }
                if ($Target.kind -eq 'recyclebin') {
                    Write-Host -ForegroundColor Yellow "Для Корзины используйте пункт 4 (диски)."
                    break
                }
                $Paths = @(Read-BroomList -Prompt "Пути через ';' (Enter — без изменений)" -Current @($Target.paths))
                if ($Paths.Count -eq 0) {
                    Write-Host -ForegroundColor Red "Цель требует хотя бы один путь."
                    break
                }
                $Target.paths = @($Paths)
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Пути цели '$($Target.name)' обновлены."
            }
            '4' {
                $Target = @($Config.targets | Where-Object { $_.kind -eq 'recyclebin' }) | Select-Object -First 1
                if (-not $Target) {
                    Write-Host -ForegroundColor Red "Цель Корзины не найдена."
                    break
                }
                $Drives = @(Read-BroomDrive -Current @($Target.drives))
                $Target.drives = @($Drives)
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Диски Корзины обновлены."
            }
            '5' {
                $Name = Read-Host "Название пользовательской папки"
                if (-not $Name.Trim()) {
                    Write-Host -ForegroundColor Red "Название не может быть пустым."
                    break
                }
                $Paths = @(Read-BroomList -Prompt "Абсолютные пути/маски через ';' (обязательно)")
                if ($Paths.Count -eq 0) {
                    Write-Host -ForegroundColor Red "Нужен хотя бы один путь."
                    break
                }
                $Id = ConvertTo-TargetId -Prefix 'custom' -Name $Name
                while (@($Config.targets | Where-Object { $_.id -eq $Id }).Count -gt 0) {
                    $Id += '-2'
                }
                $Target = [pscustomobject][ordered]@{
                    id      = $Id
                    group   = 'custom'
                    kind    = 'folder'
                    name    = $Name
                    enabled = $true
                    custom  = $true
                    paths   = @($Paths)
                }
                $Config.targets = @($Config.targets) + @($Target)
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Пользовательская папка '$Name' добавлена."
            }
            '6' {
                $Target = Select-BroomTarget -Config $Config -CustomOnly
                if (-not $Target) { break }
                $Config.targets = @($Config.targets | Where-Object { $_.id -ne $Target.id })
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Пользовательская цель '$($Target.name)' удалена."
            }
            '7' { Show-KnownBrowserMenu -Config $Config }
            '8' {
                $Profiles = Get-BroomProfile
                if ($null -eq $Profiles) { break }
                Update-BroomTarget -Config $Config -Profiles $Profiles
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Цели пересканированы. Включено: $(@($Config.targets | Where-Object { $_.enabled -eq $true }).Count) из $(@($Config.targets).Count)."
            }
            '9' { Show-ConfigCheck -Path $script:ConfigPath | Out-Null }
            '0' {
                Write-BroomConfig -Config $Config
                Write-Host -ForegroundColor Green "Конфиг сохранён: $script:ConfigPath"
                return
            }
            Default { Write-Host -ForegroundColor Red "Неверный пункт меню." }
        }
    }
}

#########################

if ($About) {
    Show-About
    exit 0
}

if ($ValidateConfig) {
    $CheckPath = $script:ConfigPath
    if (-not (Test-Path -LiteralPath $CheckPath -PathType Leaf)) {
        if (Test-Path -LiteralPath $script:TemplateConfigPath -PathType Leaf) {
            $CheckPath = $script:TemplateConfigPath
        } else {
            Write-Host -ForegroundColor Red "Конфиг не найден: $script:ConfigPath"
            exit 1
        }
    }
    if (Show-ConfigCheck -Path $CheckPath) { exit 0 } else { exit 1 }
}

$ConfigState = Initialize-BroomConfig
if ($ConfigState.Error) {
    Write-Host -ForegroundColor Red "Не удалось прочитать конфиг: $($ConfigState.Error)"
    exit 1
}
$script:Config = $ConfigState.Config

if ($ConfigState.EmptyCreated) {
    Write-Host -ForegroundColor Yellow "Шаблон конфига не найден: $script:TemplateConfigPath"
    Write-Host -ForegroundColor Yellow "Создан пустой конфиг: $script:ConfigPath"
    Write-Host -ForegroundColor Yellow "Заполните его, указав браузеры и цели: .\Broom.ps1 -Configure"
    if (-not $Configure) {
        exit 1
    }
}

$ConfigCheck = Test-BroomConfig -Path $script:ConfigPath
if (-not $ConfigCheck.IsValid) {
    Write-Host -ForegroundColor Red "Конфиг содержит ошибки:"
    $Index = 0
    foreach ($Err in $ConfigCheck.Errors) {
        $Index++
        Write-Host -ForegroundColor Red "  $Index. $Err"
    }
    exit 1
}

if ($Configure) {
    Show-ConfigureMenu -Config $script:Config
    exit 0
}

if ($Rescan) {
    $Profiles = Get-BroomProfile
    if ($null -eq $Profiles) { exit 1 }
    Update-BroomTarget -Config $script:Config -Profiles $Profiles
    Write-BroomConfig -Config $script:Config
    $Enabled = @($script:Config.targets | Where-Object { $_.enabled -eq $true }).Count
    Write-Host -ForegroundColor Green "Пересканирование завершено: целей $(@($script:Config.targets).Count), включено $Enabled. Конфиг: $script:ConfigPath"
    exit 0
}

if ($ConfigState.Created -and $ConfigState.FromTemplate) {
    $Profiles = Get-BroomProfile
    if ($null -eq $Profiles) { exit 1 }
    Update-BroomTarget -Config $script:Config -Profiles $Profiles
    Write-BroomConfig -Config $script:Config
    Write-Host -ForegroundColor Yellow "Рабочий конфиг создан из шаблона: $script:ConfigPath"
    Write-Host -ForegroundColor Yellow "Обнаружено целей: $(@($script:Config.targets).Count). Первичная настройка:"
    Show-ConfigureMenu -Config $script:Config
}

if (-not (Test-Administrator)) {
    Write-Host -ForegroundColor Red "Требуются права администратора. Запустите PowerShell от имени администратора."
    exit 1
}

$ProfileInfo = Get-UserProfile
$script:Profiles = $ProfileInfo.Names
if (-not $ProfileInfo.Success) {
    Write-LogLine 'Не удалось получить список пользователей.'
    Write-Host -ForegroundColor Red "Не удалось получить список пользователей."
    if ($script:LogPath) { Write-Host -ForegroundColor DarkGray "Подробности: $script:LogPath" }
    exit 1
}

Write-Host -ForegroundColor Yellow "Broom (Метла) - Get-Help .\Broom.ps1 -Full для подробностей"
Write-Host -ForegroundColor Gray "Лицензия и первоисточники: .\Broom.ps1 -About"

$BrowserNames = @($script:Config.targets | Where-Object { $_.group -eq 'browsers' -and $_.enabled -eq $true } | ForEach-Object { $_.name })
Show-Warning -Browsers $BrowserNames

$DidWork = $false

if ($Mode) {
    Invoke-CleanupMode -Mode $Mode
    $DidWork = $true
} else {
    while ($true) {
        $SelectedMode = Get-MenuChoice
        if ($SelectedMode -eq 0) { break }
        if ($SelectedMode -eq 4) {
            Show-ConfigCheck -Path $script:ConfigPath | Out-Null
            continue
        }
        Invoke-CleanupMode -Mode $SelectedMode
        $DidWork = $true
        break
    }
}

if ($DidWork) {
    Show-End
    if (-not $Mode) { Read-Host "Для выхода нажмите Enter" }
}

if ($script:ErrorLog.Count -gt 0) { exit 2 }
exit 0
