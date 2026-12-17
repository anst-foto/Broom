[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Отчёты и сообщения CLI')]
param()

Import-Module (Join-Path $PSScriptRoot 'Broom.Core.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Broom.Config.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Broom.Cleanup.psm1') -ErrorAction Stop
Import-Module (Join-Path $PSScriptRoot 'Broom.UI.psm1') -ErrorAction Stop

Function Get-CheckedUserProfile {
    param([Parameter(Mandatory)]$Context)
    $Info = Get-UserProfile
    if (-not $Info.Success) {
        Write-LogLine -Context $Context -Message 'Не удалось получить список пользователей.'
        Write-Host -ForegroundColor Red "Не удалось получить список пользователей."
        if ($Context.LogPath) { Write-Host -ForegroundColor DarkGray "Подробности: $($Context.LogPath)" }
        return $null
    }
    return @($Info.Names)
}

Function Invoke-BrowserCleanup {
    param([Parameter(Mandatory)]$Context)
    Show-Section -Title 'Выполняется скрипт по очистке кэша браузеров...' -Underline ('_' * 47) -Color DarkGreen
    Clear-BrowserCache -Context $Context -WhatIf:$WhatIfPreference
    Show-Summary -Context $Context
}

Function Invoke-TempCleanup {
    param([Parameter(Mandatory)]$Context)
    Show-Section -Title 'Выполняется скрипт по очистке Корзины и удалению временных файлов...' -Underline ('_' * 68) -Color DarkGreen
    Show-Section -Title 'Очистка Корзины и удаление временных файлов' -Underline ('-' * 43)
    Clear-RecycleBinContent -Context $Context -WhatIf:$WhatIfPreference
    Clear-TempContent -Context $Context -WhatIf:$WhatIfPreference
    Show-Summary -Context $Context
}

Function Invoke-FullCleanup {
    param([Parameter(Mandatory)]$Context)
    Show-Section -Title 'Выполняется скрипт по очистке кэша браузеров и Корзины, удалению временных файлов...' -Underline ('_' * 84) -Color DarkGreen
    Clear-BrowserCache -Context $Context -WhatIf:$WhatIfPreference
    Show-Section -Title 'Очистка Корзины и удаление временных файлов' -Underline ('-' * 43)
    Clear-RecycleBinContent -Context $Context -WhatIf:$WhatIfPreference
    Clear-TempContent -Context $Context -WhatIf:$WhatIfPreference
    Clear-CustomContent -Context $Context -WhatIf:$WhatIfPreference
    Show-Summary -Context $Context
}

Function Invoke-CleanupMode {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][ValidateSet(1, 2, 3)][int]$Mode
    )
    switch ($Mode) {
        1 { Invoke-BrowserCleanup -Context $Context }
        2 { Invoke-TempCleanup -Context $Context }
        3 { Invoke-FullCleanup -Context $Context }
    }
}

Function Invoke-BroomApplication {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]$Context,
        [ValidateSet(0, 1, 2, 3)][int]$Mode = 0,
        [switch]$About,
        [switch]$Configure,
        [switch]$Rescan,
        [switch]$ValidateConfig
    )
    if ($About) {
        Show-About -Context $Context
        return 0
    }

    if ($ValidateConfig) {
        $CheckPath = $Context.ConfigPath
        if (-not (Test-Path -LiteralPath $CheckPath -PathType Leaf)) {
            if (Test-Path -LiteralPath $Context.TemplateConfigPath -PathType Leaf) {
                $CheckPath = $Context.TemplateConfigPath
            } else {
                Write-Host -ForegroundColor Red "Конфиг не найден: $($Context.ConfigPath)"
                return 1
            }
        }
        if (Show-ConfigCheck -Path $CheckPath) { return 0 }
        return 1
    }

    $ConfigState = Initialize-BroomConfig -ConfigPath $Context.ConfigPath -TemplatePath $Context.TemplateConfigPath
    if ($ConfigState.Error) {
        Write-Host -ForegroundColor Red "Не удалось прочитать конфиг: $($ConfigState.Error)"
        return 1
    }
    $Context.Config = $ConfigState.Config

    if ($ConfigState.EmptyCreated) {
        Write-Host -ForegroundColor Yellow "Шаблон конфига не найден: $($Context.TemplateConfigPath)"
        Write-Host -ForegroundColor Yellow "Создан пустой конфиг: $($Context.ConfigPath)"
        Write-Host -ForegroundColor Yellow "Заполните его, указав браузеры и цели: .\Broom.ps1 -Configure"
        if (-not $Configure) {
            return 1
        }
    }

    $ConfigCheck = Test-BroomConfig -Path $Context.ConfigPath
    if (-not $ConfigCheck.IsValid) {
        Write-Host -ForegroundColor Red "Конфиг содержит ошибки:"
        $Index = 0
        foreach ($Err in $ConfigCheck.Errors) {
            $Index++
            Write-Host -ForegroundColor Red "  $Index. $Err"
        }
        return 1
    }

    if ($Configure) {
        Show-ConfigureMenu -Context $Context
        return 0
    }

    if ($Rescan) {
        $Profiles = Get-CheckedUserProfile -Context $Context
        if ($null -eq $Profiles) { return 1 }
        Update-BroomTarget -Config $Context.Config -Profiles $Profiles -UsersRoot $Context.UsersRoot
        Write-BroomConfig -Config $Context.Config -Path $Context.ConfigPath
        $Enabled = @($Context.Config.targets | Where-Object { $_.enabled -eq $true }).Count
        Write-Host -ForegroundColor Green "Пересканирование завершено: целей $(@($Context.Config.targets).Count), включено $Enabled. Конфиг: $($Context.ConfigPath)"
        return 0
    }

    if ($ConfigState.Created -and $ConfigState.FromTemplate) {
        $Profiles = Get-CheckedUserProfile -Context $Context
        if ($null -eq $Profiles) { return 1 }
        Update-BroomTarget -Config $Context.Config -Profiles $Profiles -UsersRoot $Context.UsersRoot
        Write-BroomConfig -Config $Context.Config -Path $Context.ConfigPath
        Write-Host -ForegroundColor Yellow "Рабочий конфиг создан из шаблона: $($Context.ConfigPath)"
        Write-Host -ForegroundColor Yellow "Обнаружено целей: $(@($Context.Config.targets).Count). Первичная настройка:"
        Show-ConfigureMenu -Context $Context
    }

    if (-not (Test-Administrator)) {
        Write-Host -ForegroundColor Red "Требуются права администратора. Запустите PowerShell от имени администратора."
        return 1
    }

    $Profiles = Get-CheckedUserProfile -Context $Context
    if ($null -eq $Profiles) { return 1 }
    $Context.Profiles = @($Profiles)

    Write-Host -ForegroundColor Yellow "Broom (Метла) - Get-Help .\Broom.ps1 -Full для подробностей"
    Write-Host -ForegroundColor Gray "Лицензия и первоисточники: .\Broom.ps1 -About"

    $BrowserNames = @($Context.Config.targets | Where-Object { $_.group -eq 'browsers' -and $_.enabled -eq $true } | ForEach-Object { $_.name })
    Show-Warning -Browsers $BrowserNames

    $DidWork = $false

    if ($Mode) {
        Invoke-CleanupMode -Context $Context -Mode $Mode
        $DidWork = $true
    } else {
        while ($true) {
            $SelectedMode = Get-MenuChoice
            if ($SelectedMode -eq 0) { break }
            if ($SelectedMode -eq 4) {
                Show-ConfigCheck -Path $Context.ConfigPath | Out-Null
                continue
            }
            Invoke-CleanupMode -Context $Context -Mode $SelectedMode
            $DidWork = $true
            break
        }
    }

    if ($DidWork) {
        Show-End
        if (-not $Mode) { Read-Host "Для выхода нажмите Enter" }
    }

    if ($Context.ErrorLog.Count -gt 0) { return 2 }
    return 0
}

Export-ModuleMember -Function @(
    'Invoke-BrowserCleanup',
    'Invoke-TempCleanup',
    'Invoke-FullCleanup',
    'Invoke-CleanupMode',
    'Invoke-BroomApplication'
)
