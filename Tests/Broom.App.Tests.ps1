BeforeAll {
    $RepoRoot = Split-Path -Path $PSScriptRoot -Parent
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Core.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Config.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.UI.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Cleanup.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.App.psm1') -Force
}

Describe 'Broom.App: служебные режимы' {
    It '-About возвращает код 0' {
        $root = Join-Path $TestDrive 'about'
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath (Join-Path $root 'config.json') -TemplateConfigPath (Join-Path $root 'template.json')
        (Invoke-BroomApplication -Context $context -About 6>$null) | Should -Be 0
    }

    It '-ValidateConfig проверяет шаблон, если рабочего конфига нет' {
        $root = Join-Path $TestDrive 'validate'
        $template = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath (Join-Path $root 'missing.json') -TemplateConfigPath $template
        (Invoke-BroomApplication -Context $context -ValidateConfig 6>$null) | Should -Be 0
    }

    It '-ValidateConfig возвращает 1 для невалидного конфига' {
        $root = Join-Path $TestDrive 'validate-bad'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $configPath = Join-Path $root 'broom.config.json'
        Set-Content -LiteralPath $configPath -Value '{"version":2,"knownBrowsers":{},"targets":[]}' -Encoding UTF8
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        (Invoke-BroomApplication -Context $context -ValidateConfig 6>$null) | Should -Be 1
    }

    It '-ValidateConfig возвращает 1, если конфига и шаблона нет' {
        $root = Join-Path $TestDrive 'validate-none'
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath (Join-Path $root 'missing.json') -TemplateConfigPath (Join-Path $root 'missing-template.json')
        (Invoke-BroomApplication -Context $context -ValidateConfig 6>$null) | Should -Be 1
    }
}

Describe 'Broom.App: создание конфига и настройка' {
    It 'создаёт пустой конфиг без шаблона и выводит сообщение' {
        $root = Join-Path $TestDrive 'empty-create'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $configPath = Join-Path $root 'broom.config.json'
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        $info = $null
        $code = Invoke-BroomApplication -Context $context -InformationVariable info
        $code | Should -Be 1
        (Test-Path -LiteralPath $configPath) | Should -BeTrue
        (Test-BroomConfig -Path $configPath).IsValid | Should -BeTrue
        ($info | Out-String) | Should -Match 'Создан пустой конфиг'
        ($info | Out-String) | Should -Match '-Configure'
    }

    It '-Configure для пустого конфига открывает меню и сохраняет его' {
        $root = Join-Path $TestDrive 'configure-empty'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $configPath = Join-Path $root 'broom.config.json'
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        Mock -CommandName Read-Host -ModuleName Broom.UI { '0' }
        (Invoke-BroomApplication -Context $context -Configure 6>$null) | Should -Be 0
        (Test-Path -LiteralPath $configPath) | Should -BeTrue
        (Test-BroomConfig -Path $configPath).IsValid | Should -BeTrue
    }

    It 'первый запуск с шаблоном сканирует цели и показывает первичную настройку' {
        $root = Join-Path $TestDrive 'first-run'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $usersRoot = Join-Path $root 'users'
        New-Item -Path (Join-Path $usersRoot 'Alice') -ItemType Directory -Force | Out-Null
        $template = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'
        $configPath = Join-Path $root 'broom.config.json'
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath $template -UsersRoot $usersRoot
        Mock -CommandName Get-UserProfile -ModuleName Broom.App { [pscustomobject]@{ Names = @('Alice'); Success = $true } }
        Mock -CommandName Show-ConfigureMenu -ModuleName Broom.App {}
        Mock -CommandName Test-Administrator -ModuleName Broom.App { $true }
        Mock -CommandName Get-CimInstance -ModuleName Broom.Config { @([pscustomobject]@{ DeviceID = 'C:' }) }
        (Invoke-BroomApplication -Context $context -Mode 1 6>$null) | Should -Be 0
        (Test-Path -LiteralPath $configPath) | Should -BeTrue
        $saved = Read-BroomConfig -Path $configPath
        $saved.scannedAt | Should -Not -BeNullOrEmpty
        @($saved.targets | Where-Object { $_.id -eq 'recyclebin' }).Count | Should -Be 1
        Should -Invoke -CommandName Show-ConfigureMenu -ModuleName Broom.App -Times 1 -Exactly
    }
}

Describe 'Broom.App: сканирование и очистка' {
    It '-Rescan обновляет targets по knownBrowsers' {
        $root = Join-Path $TestDrive 'rescan'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $usersRoot = Join-Path $root 'users'
        $cacheDir = Join-Path $usersRoot 'Alice\AppData\Local\TestBrowser\Cache\Cache_Data'
        New-Item -Path $cacheDir -ItemType Directory -Force | Out-Null
        $configPath = Join-Path $root 'broom.config.json'
        $config = [pscustomobject][ordered]@{
            version = 1
            scannedAt = $null
            knownBrowsers = [pscustomobject][ordered]@{
                'Test Browser' = [pscustomobject][ordered]@{ installPaths = @(); cachePaths = @('AppData\Local\TestBrowser\Cache\Cache_Data\*') }
            }
            targets = @()
        }
        Write-BroomConfig -Config $config -Path $configPath
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json') -UsersRoot $usersRoot
        Mock -CommandName Get-UserProfile -ModuleName Broom.App { [pscustomobject]@{ Names = @('Alice'); Success = $true } }
        Mock -CommandName Get-CimInstance -ModuleName Broom.Config { @([pscustomobject]@{ DeviceID = 'C:' }) }
        (Invoke-BroomApplication -Context $context -Rescan 6>$null) | Should -Be 0
        $saved = Read-BroomConfig -Path $configPath
        @($saved.targets | Where-Object { $_.id -eq 'browser:test-browser' }).Count | Should -Be 1
        $saved.scannedAt | Should -Not -BeNullOrEmpty
        (Test-BroomConfig -Path $configPath).IsValid | Should -BeTrue
    }

    It '-Mode 3 очищает браузеры, Temp и пользовательские папки' {
        $root = Join-Path $TestDrive 'cleanup'
        $browserDir = Join-Path $root 'browser'
        $tempDir = Join-Path $root 'temp'
        $customDir = Join-Path $root 'custom'
        foreach ($dir in @($browserDir, $tempDir, $customDir)) {
            New-Item -Path $dir -ItemType Directory -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $dir 'file.txt') -Value 'x'
        }
        $configPath = Join-Path $root 'broom.config.json'
        $config = [pscustomobject][ordered]@{
            version = 1
            scannedAt = $null
            knownBrowsers = [pscustomobject]@{}
            targets = @(
                [pscustomobject][ordered]@{ id = 'browser:test'; group = 'browsers'; kind = 'browser'; name = 'Test'; enabled = $true; custom = $false; paths = @((Join-Path $browserDir '*')) },
                [pscustomobject][ordered]@{ id = 'temp:test'; group = 'temp'; kind = 'folder'; name = 'Temp'; enabled = $true; custom = $false; paths = @((Join-Path $tempDir '*')) },
                [pscustomobject][ordered]@{ id = 'custom:test'; group = 'custom'; kind = 'folder'; name = 'Custom'; enabled = $true; custom = $true; paths = @((Join-Path $customDir '*')) },
                [pscustomobject][ordered]@{ id = 'recyclebin'; group = 'recyclebin'; kind = 'recyclebin'; name = 'Корзина'; enabled = $false; custom = $false; drives = @('C:') }
            )
        }
        Write-BroomConfig -Config $config -Path $configPath
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        Mock -CommandName Test-Administrator -ModuleName Broom.App { $true }
        Mock -CommandName Get-UserProfile -ModuleName Broom.App { [pscustomobject]@{ Names = @('Alice'); Success = $true } }
        (Invoke-BroomApplication -Context $context -Mode 3 6>$null) | Should -Be 0
        (Test-Path -LiteralPath (Join-Path $browserDir 'file.txt')) | Should -BeFalse
        (Test-Path -LiteralPath (Join-Path $tempDir 'file.txt')) | Should -BeFalse
        (Test-Path -LiteralPath (Join-Path $customDir 'file.txt')) | Should -BeFalse
        $context.DeleteCount | Should -Be 3
        $context.ErrorLog.Count | Should -Be 0
    }

    It '-Mode 3 -WhatIf не удаляет файлы' {
        $root = Join-Path $TestDrive 'cleanup-whatif'
        $customDir = Join-Path $root 'custom'
        New-Item -Path $customDir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $customDir 'file.txt') -Value 'x'
        $configPath = Join-Path $root 'broom.config.json'
        $config = [pscustomobject][ordered]@{
            version = 1
            scannedAt = $null
            knownBrowsers = [pscustomobject]@{}
            targets = @(
                [pscustomobject][ordered]@{ id = 'custom:test'; group = 'custom'; kind = 'folder'; name = 'Custom'; enabled = $true; custom = $true; paths = @((Join-Path $customDir '*')) }
            )
        }
        Write-BroomConfig -Config $config -Path $configPath
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        Mock -CommandName Test-Administrator -ModuleName Broom.App { $true }
        Mock -CommandName Get-UserProfile -ModuleName Broom.App { [pscustomobject]@{ Names = @('Alice'); Success = $true } }
        (Invoke-BroomApplication -Context $context -Mode 3 -WhatIf 6>$null) | Should -Be 0
        (Test-Path -LiteralPath (Join-Path $customDir 'file.txt')) | Should -BeTrue
        $context.DeleteCount | Should -Be 0
    }

    It 'возвращает 1 без прав администратора' {
        $root = Join-Path $TestDrive 'no-admin'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $configPath = Join-Path $root 'broom.config.json'
        $config = [pscustomobject][ordered]@{ version = 1; scannedAt = $null; knownBrowsers = [pscustomobject]@{}; targets = @() }
        Write-BroomConfig -Config $config -Path $configPath
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        Mock -CommandName Test-Administrator -ModuleName Broom.App { $false }
        (Invoke-BroomApplication -Context $context -Mode 3 6>$null) | Should -Be 1
    }

    It 'возвращает 1 для невалидного рабочего конфига' {
        $root = Join-Path $TestDrive 'invalid'
        New-Item -Path $root -ItemType Directory -Force | Out-Null
        $configPath = Join-Path $root 'broom.config.json'
        Set-Content -LiteralPath $configPath -Value '{"version":2,"knownBrowsers":{},"targets":[]}' -Encoding UTF8
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        (Invoke-BroomApplication -Context $context -Mode 1 6>$null) | Should -Be 1
    }

    It 'возвращает 2 при ошибках удаления' {
        $root = Join-Path $TestDrive 'errors'
        $customDir = Join-Path $root 'custom'
        New-Item -Path $customDir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $customDir 'file.txt') -Value 'x'
        $configPath = Join-Path $root 'broom.config.json'
        $config = [pscustomobject][ordered]@{
            version = 1
            scannedAt = $null
            knownBrowsers = [pscustomobject]@{}
            targets = @(
                [pscustomobject][ordered]@{ id = 'custom:test'; group = 'custom'; kind = 'folder'; name = 'Custom'; enabled = $true; custom = $true; paths = @((Join-Path $customDir '*')) }
            )
        }
        Write-BroomConfig -Config $config -Path $configPath
        $context = New-BroomContext -LogPath (Join-Path $root 'broom.log') -ConfigPath $configPath -TemplateConfigPath (Join-Path $root 'missing-template.json')
        Mock -CommandName Test-Administrator -ModuleName Broom.App { $true }
        Mock -CommandName Get-UserProfile -ModuleName Broom.App { [pscustomobject]@{ Names = @('Alice'); Success = $true } }
        Mock -CommandName Remove-Item -ModuleName Broom.Cleanup { throw 'denied' }
        (Invoke-BroomApplication -Context $context -Mode 3 6>$null) | Should -Be 2
        $context.ErrorLog.Count | Should -Be 1
        $context.ErrorLog[0] | Should -Match 'denied'
    }
}
