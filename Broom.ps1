<#PSScriptInfo

.VERSION 0.29.4

.GUID 1b158786-70ac-433f-b3f3-87b9e1baac75

.AUTHOR An.St.

.COPYRIGHT © Starinin Andrey (AnSt), 2017; © Автономное учреждение Воронежской области 'Многофункциональный центр предоставления государственных и муниципальных услуг', 2017

.LICENSE MIT License

.LICENSEURI https://github.com/anst-foto/Broom/blob/master/LICENSE

.PROJECTURI https://github.com/anst-foto/Broom

.RELEASENOTES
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
 Скрипт очищает кэши поддерживаемых браузеров у всех пользователей компьютера,
 очищает Корзину Windows и удаляет временные файлы. Требуется запуск от имени администратора.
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

.NOTES
 Broom (Метла)
 Очистка кэша браузеров и Корзины, удаление временных файлов.
 MIT License.

 Первоначальный код: Lee Bhogal, Paradise Computing Ltd, 2014 - https://github.com/lemtek/Powershell
 Обновления: Vlodko Dmitry (ZiTLi), 2020.
 Сборка EXE: модуль PS2EXE (Markus Scholtes) из PowerShell Gallery.

 Журнал ошибок по умолчанию: %LOCALAPPDATA%\Broom\broom.log
 Коды возврата: 0 - без ошибок, 2 - были неудачные удаления, 1 - не удалось получить список пользователей.
#>

[CmdletBinding(SupportsShouldProcess)]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Интерактивное меню и отчёты для консоли')]
param(
    [ValidateSet(1, 2, 3)]
    [int]$Mode,
    [switch]$About,
    [string]$LogPath = (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom\broom.log')
)

$script:LogPath = $LogPath

#Requires -Version 5.1

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:ErrorLog = [System.Collections.Generic.List[string]]::new()
$script:DeleteCount = 0
$script:UsersRoot = 'C:\Users'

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
    $Items = @(Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue)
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

Function Get-BrowserCacheRule {
    $Local = 'AppData\Local'
    $Roaming = 'AppData\Roaming'
    $UserData = 'User Data\Default'
    $CacheSub = @('Cache\Cache_Data\*', 'Code Cache\*', 'GPUCache\*', 'Service Worker\CacheStorage\*', 'ShaderCache\*')
    $Rules = [ordered]@{}

    foreach ($ProfileName in @('Microsoft\Edge', 'Microsoft\Edge SxS')) {
        $Rules["Microsoft Edge ($ProfileName)"] = @($CacheSub | ForEach-Object { "$Local\$ProfileName\$UserData\$_" })
    }
    $Rules['Cent Browser'] = @($CacheSub | ForEach-Object { "$Local\CentBrowser\$UserData\$_" })
    $Rules['Vivaldi'] = @($CacheSub | ForEach-Object { "$Local\Vivaldi\$UserData\$_" })
    $Rules['Google Chrome'] = @($CacheSub | ForEach-Object { "$Local\Google\Chrome\$UserData\$_" })
    $Rules['Chromium'] = @($CacheSub | ForEach-Object { "$Local\Chromium\$UserData\$_" })
    $Rules['Яндекс.Браузер'] = @($CacheSub | ForEach-Object { "$Local\Yandex\YandexBrowser\$UserData\$_" })
    $Rules['Opera'] = @(
        "$Local\Opera Software\Opera Stable\Cache\*",
        "$Local\Opera Software\Opera Stable\Code Cache\*",
        "$Roaming\Opera Software\Opera Stable\GPUCache\*"
    )
    $Rules['Mozilla Firefox'] = @(
        "$Local\Mozilla\Firefox\Profiles\*\cache2\entries\*",
        "$Local\Mozilla\Firefox\Profiles\*\startupCache\*",
        "$Local\Mozilla\Firefox\Profiles\*\thumbnails\*",
        "$Roaming\Mozilla\Firefox\Profiles\*\datareporting\archived\*"
    )
    $Rules['Internet Explorer'] = @(
        "$Local\Microsoft\Windows\INetCache\*",
        "$Local\Microsoft\Windows\WebCache\*",
        "$Local\Microsoft\Windows\WER\*"
    )
    return $Rules
}

Function Get-UserProfile {
    $Profiles = @(Get-CimInstance -ClassName Win32_UserProfile -ErrorAction SilentlyContinue |
        Where-Object { $_.Special -eq $false -and $_.LocalPath } |
        ForEach-Object { Split-Path -Path ($_.LocalPath -replace '\\', '\') -Leaf })
    return [pscustomobject]@{
        Names   = $Profiles
        Success = ($Profiles.Count -gt 0)
    }
}

Function Test-Administrator {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

Function Get-BrowserCacheTarget {
    param(
        [hashtable]$Rules,
        [string[]]$Profiles,
        [string[]]$Skip
    )
    foreach ($Name in $Rules.Keys) {
        if ($Skip -contains $Name) { continue }
        foreach ($ProfileName in $Profiles) {
            $UserRoot = Join-Path $script:UsersRoot $ProfileName
            foreach ($Relative in $Rules[$Name]) {
                $Absolute = Join-Path $UserRoot $Relative
                if (Test-Path -LiteralPath (Split-Path -Path $Absolute -Parent) -ErrorAction SilentlyContinue) {
                    [pscustomobject]@{ Browser = $Name; Path = $Absolute }
                }
            }
        }
    }
}

Function Clear-BrowserCache {
    param([string[]]$Skip)
    $Rules = Get-BrowserCacheRule
    $Targets = @(Get-BrowserCacheTarget -Rules $Rules -Profiles $script:Profiles -Skip $Skip)
    foreach ($Name in $Rules.Keys) {
        if ($Skip -contains $Name) { continue }
        Show-Section -Title "Очистка кэша $Name" -Underline ('-' * (14 + $Name.Length))
        foreach ($Target in @($Targets | Where-Object { $_.Browser -eq $Name })) {
            Remove-Target -Path $Target.Path
        }
    }
}

Function Clear-RecycleBinContent {
    [CmdletBinding(SupportsShouldProcess)]
    param()

    $Drives = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ErrorAction SilentlyContinue)
    foreach ($Drive in $Drives) {
        if ($PSCmdlet.ShouldProcess("$($Drive.DeviceID) Корзина", 'Очистить')) {
            try {
                Clear-RecycleBin -DriveLetter $Drive.DeviceID.Substring(0, 1) -Force -ErrorAction Stop
            }
            catch {
                Write-LogLine "Корзина $($Drive.DeviceID): $($_.Exception.Message)"
            }
        }
    }
}

Function Clear-TempContent {
    [CmdletBinding(SupportsShouldProcess)]
    param()

    Remove-Target -Path "$env:SystemRoot\Temp\*" -WhatIf:$WhatIfPreference
    if (Test-Path -LiteralPath 'C:\Temp' -PathType Container) {
        Remove-Target -Path 'C:\Temp\*' -WhatIf:$WhatIfPreference
    }

    foreach ($ProfileName in $script:Profiles) {
        $UserRoot = Join-Path $script:UsersRoot $ProfileName
        Remove-Target -Path (Join-Path $UserRoot 'AppData\Local\Temp\*') -WhatIf:$WhatIfPreference
        Remove-Target -Path (Join-Path $UserRoot 'AppData\Local\Microsoft\Windows\AppCache\*') -WhatIf:$WhatIfPreference
    }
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
    Write-Host -ForegroundColor Yellow "*******************************************************"
    Write-Host -ForegroundColor Gray "Подробности: Get-Help .\Broom.ps1 -Full"
}

Function Show-Warning {
    ""
    Write-Host -ForegroundColor Red "                    Закройте все браузеры!"
    ""
    Write-Host -ForegroundColor Red "Edge / Edge SxS   Vivaldi     Cent Browser"
    Write-Host -ForegroundColor Red "Mozilla Firefox   Google Chrome   Chromium"
    Write-Host -ForegroundColor Red "Яндекс.Браузер    Opera       Internet Explorer"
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
        [Parameter(Mandatory)]
        [ValidateSet(1, 2, 3)]
        [int]$Mode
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
    Write-Host -ForegroundColor Yellow "4. Выход"
    ""
    Write-Host -ForegroundColor Gray "*******************************************************"
    ""
    $Choice = Read-Host "Для продолжения введите номер режима очистки"
    switch ($Choice) {
        1 { return 1 }
        2 { return 2 }
        3 { return 3 }
        4 {
            Write-Host -ForegroundColor Red "Выход..."
            return 0
        }
        Default {
            Write-Host -ForegroundColor Red "Не правильно выбран режим"
            return 0
        }
    }
}

#########################

if ($About) {
    Show-About
    exit 0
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
Show-Warning

$DidWork = $false

if ($Mode) {
    Invoke-CleanupMode -Mode $Mode
    $DidWork = $true
} else {
    $SelectedMode = Get-MenuChoice
    if ($SelectedMode) {
        Invoke-CleanupMode -Mode $SelectedMode
        $DidWork = $true
    }
}

if ($DidWork) {
    Show-End
    if (-not $Mode) { Read-Host "Для выхода нажмите Enter" }
}

if ($script:ErrorLog.Count -gt 0) { exit 2 }
exit 0
