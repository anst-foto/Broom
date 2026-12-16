[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Интерактивное меню и отчёты для консоли')]
param()

Import-Module (Join-Path $PSScriptRoot 'Broom.Core.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Broom.Config.psm1') -ErrorAction Stop

Function Show-About {
    param([Parameter(Mandatory)]$Context)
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
    Write-Host -ForegroundColor Gray "Журнал ошибок: $($Context.LogPath)"
    Write-Host -ForegroundColor Gray "Конфиг: $($Context.ConfigPath)"
    Write-Host -ForegroundColor Yellow "*******************************************************"
    Write-Host -ForegroundColor Gray "Подробности: Get-Help .\Broom.ps1 -Full"
}

Function Show-Warning {
    param([string[]]$Browsers = @())
    Write-Host ""
    Write-Host -ForegroundColor Red "                    Закройте все браузеры!"
    Write-Host ""
    if ($Browsers.Count -gt 0) {
        Write-Host -ForegroundColor Red ($Browsers -join '   ')
    }
    Write-Host ""
    Write-Host -ForegroundColor Gray "*******************************************************"
}

Function Show-End {
    Write-Host ""
    Write-Host -ForegroundColor Red "*******************************************************"
    Write-Host -ForegroundColor Red "Все задачи выполнены!"
    Write-Host -ForegroundColor Red "*******************************************************"
    Write-Host ""
}

Function Show-Section {
    param(
        [Parameter(Mandatory)][string]$Title,
        [Parameter(Mandatory)][string]$Underline,
        [System.ConsoleColor]$Color = 'Green'
    )
    Write-Host -ForegroundColor $Color $Title
    Write-Host -ForegroundColor $Color $Underline
    Write-Host ""
}

Function Show-Summary {
    param([Parameter(Mandatory)]$Context)
    Write-Host -ForegroundColor Gray "Удалено объектов: $($Context.DeleteCount)"
    $Count = $Context.ErrorLog.Count
    if ($Count -gt 0) {
        Write-Host -ForegroundColor DarkYellow "Не удалось удалить объектов: $Count"
        $Context.ErrorLog | Select-Object -First 20 | ForEach-Object { Write-Host -ForegroundColor DarkGray "  $_" }
        if ($Count -gt 20) { Write-Host -ForegroundColor DarkGray "  ... ещё $($Count - 20)" }
        if ($Context.LogPath) { Write-Host -ForegroundColor DarkGray "Подробности: $($Context.LogPath)" }
    }
}

Function Show-ConfigCheck {
    param([Parameter(Mandatory)][string]$Path)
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

Function Get-MenuChoice {
    Write-Host ""
    Write-Host -ForegroundColor Yellow "Выберите режим очистки:"
    Write-Host -ForegroundColor Yellow "1. Очистить только кэши браузеров"
    Write-Host -ForegroundColor Yellow "2. Очистить только Корзину и временные файлы (RecycleBin & Temp)"
    Write-Host -ForegroundColor Yellow "3. Очистить кэши браузеров и Корзину с временными файлами (RecycleBin & Temp)"
    Write-Host -ForegroundColor Yellow "4. Проверить конфиг"
    Write-Host -ForegroundColor Yellow "5. Выход"
    Write-Host ""
    Write-Host -ForegroundColor Gray "*******************************************************"
    Write-Host ""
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
    param([Parameter(Mandatory)]$Context)
    $Config = $Context.Config
    while ($true) {
        Write-Host ""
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
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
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
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
                Write-Host -ForegroundColor Green "Браузер '$Name' обновлён."
            }
            '4' {
                $Name = Select-KnownBrowser -Config $Config
                if (-not $Name) { break }
                $Config.knownBrowsers.PSObject.Properties.Remove($Name)
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
                Write-Host -ForegroundColor Green "Браузер '$Name' удалён. Пересканируйте цели (пункт 8), чтобы обновить targets."
            }
            '0' { return }
            Default { Write-Host -ForegroundColor Red "Неверный пункт меню." }
        }
    }
}

Function Show-ConfigureMenu {
    param([Parameter(Mandatory)]$Context)
    $Config = $Context.Config
    while ($true) {
        Write-Host ""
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
                    Write-BroomConfig -Config $Config -Path $Context.ConfigPath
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
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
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
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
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
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
                Write-Host -ForegroundColor Green "Пользовательская папка '$Name' добавлена."
            }
            '6' {
                $Target = Select-BroomTarget -Config $Config -CustomOnly
                if (-not $Target) { break }
                $Config.targets = @($Config.targets | Where-Object { $_.id -ne $Target.id })
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
                Write-Host -ForegroundColor Green "Пользовательская цель '$($Target.name)' удалена."
            }
            '7' { Show-KnownBrowserMenu -Context $Context }
            '8' {
                $ProfileInfo = Get-UserProfile
                if (-not $ProfileInfo.Success) {
                    Write-Host -ForegroundColor Red "Не удалось получить список пользователей."
                    break
                }
                Update-BroomTarget -Config $Config -Profiles $ProfileInfo.Names -UsersRoot $Context.UsersRoot
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
                Write-Host -ForegroundColor Green "Цели пересканированы. Включено: $(@($Config.targets | Where-Object { $_.enabled -eq $true }).Count) из $(@($Config.targets).Count)."
            }
            '9' { Show-ConfigCheck -Path $Context.ConfigPath | Out-Null }
            '0' {
                Write-BroomConfig -Config $Config -Path $Context.ConfigPath
                Write-Host -ForegroundColor Green "Конфиг сохранён: $($Context.ConfigPath)"
                return
            }
            Default { Write-Host -ForegroundColor Red "Неверный пункт меню." }
        }
    }
}

Export-ModuleMember -Function @(
    'Show-About',
    'Show-Warning',
    'Show-End',
    'Show-Section',
    'Show-Summary',
    'Show-ConfigCheck',
    'Get-MenuChoice',
    'Read-BroomList',
    'Read-BroomDrive',
    'Select-BroomTarget',
    'Select-KnownBrowser',
    'Show-BroomConfig',
    'Show-KnownBrowserMenu',
    'Show-ConfigureMenu'
)
