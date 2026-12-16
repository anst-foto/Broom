BeforeAll {
    $RepoRoot = Split-Path -Path $PSScriptRoot -Parent
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Core.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Config.psm1') -Force

    Function Write-TestJsonFile {
        param([string]$Path, [string]$Json)
        $Directory = Split-Path -Path $Path -Parent
        if (-not (Test-Path -LiteralPath $Directory)) {
            New-Item -Path $Directory -ItemType Directory -Force | Out-Null
        }
        Set-Content -LiteralPath $Path -Value $Json -Encoding UTF8
    }
}

Describe 'Broom.Config: проверка конфига' {
    It 'шаблон репозитория проходит проверку' {
        $templatePath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'
        $result = Test-BroomConfig -Path $templatePath
        $result.IsValid | Should -BeTrue
        @($result.Errors).Count | Should -Be 0
    }

    It 'принимает корректный минимальный конфиг с Корзиной' {
        $path = Join-Path $TestDrive 'valid.json'
        Write-TestJsonFile -Path $path -Json '{"version":1,"scannedAt":null,"knownBrowsers":{},"targets":[{"id":"recyclebin","group":"recyclebin","kind":"recyclebin","name":"Корзина","enabled":true,"custom":false,"drives":["C:"]}]}'
        (Test-BroomConfig -Path $path).IsValid | Should -BeTrue
    }

    It 'отклоняет неизвестный корневой ключ и неверную версию' {
        $path = Join-Path $TestDrive 'bad-root.json'
        Write-TestJsonFile -Path $path -Json '{"version":2,"knownBrowsers":{},"targets":[],"extra":true}'
        $result = Test-BroomConfig -Path $path
        $result.IsValid | Should -BeFalse
        ($result.Errors -join ' ') | Should -Match 'extra'
        ($result.Errors -join ' ') | Should -Match 'version'
    }

    It 'отклоняет невалидное описание браузера' {
        $path = Join-Path $TestDrive 'bad-browser.json'
        Write-TestJsonFile -Path $path -Json '{"version":1,"knownBrowsers":{"Bad":{"installPaths":[],"cachePaths":[],"extra":1}},"targets":[]}'
        $result = Test-BroomConfig -Path $path
        $result.IsValid | Should -BeFalse
        ($result.Errors -join ' ') | Should -Match 'cachePaths'
        ($result.Errors -join ' ') | Should -Match 'extra'
    }

    It 'отклоняет несовместимые kind/group и отсутствие paths/drives' {
        $path = Join-Path $TestDrive 'bad-targets.json'
        Write-TestJsonFile -Path $path -Json '{"version":1,"knownBrowsers":{},"targets":[{"id":"x","group":"temp","kind":"browser","name":"X","enabled":true,"custom":false},{"id":"y","group":"recyclebin","kind":"recyclebin","name":"Y","enabled":true,"custom":false,"drives":["ZZ"]},{"id":"y","group":"custom","kind":"folder","name":"Z","enabled":true,"custom":false,"paths":[]}]}'
        $result = Test-BroomConfig -Path $path
        $result.IsValid | Should -BeFalse
        $text = $result.Errors -join ' '
        $text | Should -Match "group 'browsers'"
        $text | Should -Match 'дубликат'
        $text | Should -Match 'не является буквой диска'
        $text | Should -Match 'не должен быть пустым'
    }

    It 'отклоняет null-значения вместо массивов' {
        $path = Join-Path $TestDrive 'nulls.json'
        Write-TestJsonFile -Path $path -Json '{"version":1,"knownBrowsers":{"B":{"installPaths":null,"cachePaths":[]}},"targets":[null]}'
        $result = Test-BroomConfig -Path $path
        $result.IsValid | Should -BeFalse
        @($result.Errors).Count | Should -BeGreaterThan 0
    }

    It 'отклоняет отсутствующий файл и невалидный JSON' {
        $missing = Join-Path $TestDrive 'missing.json'
        (Test-BroomConfig -Path $missing).IsValid | Should -BeFalse
        $badJson = Join-Path $TestDrive 'bad.json'
        Write-TestJsonFile -Path $badJson -Json '{ not json'
        $result = Test-BroomConfig -Path $badJson
        $result.IsValid | Should -BeFalse
        ($result.Errors -join ' ') | Should -Match 'JSON'
    }
}

Describe 'Broom.Config: чтение и запись' {
    It 'New-BroomConfig создаёт валидный пустой конфиг' {
        $path = Join-Path $TestDrive 'new.json'
        $config = New-BroomConfig -Path $path
        (Test-Path -LiteralPath $path) | Should -BeTrue
        $config.version | Should -Be 1
        @($config.knownBrowsers.PSObject.Properties).Count | Should -Be 0
        @($config.targets).Count | Should -Be 0
        (Test-BroomConfig -Path $path).IsValid | Should -BeTrue
    }

    It 'Initialize-BroomConfig копирует шаблон при отсутствии рабочего конфига' {
        $template = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'
        $working = Join-Path $TestDrive 'working\broom.config.json'
        $state = Initialize-BroomConfig -ConfigPath $working -TemplatePath $template
        $state.Error | Should -Be $null
        $state.Created | Should -BeTrue
        $state.FromTemplate | Should -BeTrue
        $state.EmptyCreated | Should -BeFalse
        (Test-Path -LiteralPath $working) | Should -BeTrue
        @($state.Config.knownBrowsers.PSObject.Properties).Count | Should -BeGreaterThan 0
    }

    It 'Initialize-BroomConfig использует существующий рабочий конфиг' {
        $template = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'
        $working = Join-Path $TestDrive 'existing.json'
        New-BroomConfig -Path $working | Out-Null
        $state = Initialize-BroomConfig -ConfigPath $working -TemplatePath $template
        $state.Created | Should -BeFalse
        $state.FromTemplate | Should -BeFalse
        @($state.Config.knownBrowsers.PSObject.Properties).Count | Should -Be 0
    }

    It 'Initialize-BroomConfig создаёт пустой конфиг без шаблона' {
        $working = Join-Path $TestDrive 'empty.json'
        $state = Initialize-BroomConfig -ConfigPath $working -TemplatePath (Join-Path $TestDrive 'missing-template.json')
        $state.EmptyCreated | Should -BeTrue
        $state.FromTemplate | Should -BeFalse
        (Test-Path -LiteralPath $working) | Should -BeTrue
        (Test-BroomConfig -Path $working).IsValid | Should -BeTrue
    }

    It 'Read-BroomConfig выбрасывает ошибку для отсутствующего и пустого файла' {
        { Read-BroomConfig -Path (Join-Path $TestDrive 'missing.json') } | Should -Throw
        $empty = Join-Path $TestDrive 'empty-file.json'
        Write-TestJsonFile -Path $empty -Json ''
        { Read-BroomConfig -Path $empty } | Should -Throw
    }
}

Describe 'Broom.Config: вспомогательные функции' {
    It 'Test-BroomPathPattern учитывает маску в конце пути' {
        $dir = Join-Path $TestDrive 'cache'
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
        (Test-BroomPathPattern -Path (Join-Path $dir '*')) | Should -BeTrue
        (Test-BroomPathPattern -Path (Join-Path $TestDrive 'missing\*')) | Should -BeFalse
        (Test-BroomPathPattern -Path '') | Should -BeFalse
    }

    It 'ConvertTo-TargetId формирует читаемый идентификатор' {
        ConvertTo-TargetId -Prefix 'browser' -Name 'Google Chrome' | Should -Be 'browser:google-chrome'
        ConvertTo-TargetId -Prefix 'browser' -Name 'Яндекс.Браузер' | Should -Be 'browser:яндекс-браузер'
        ConvertTo-TargetId -Prefix 'custom' -Name '!!!' | Should -Be 'custom:item'
    }
}

Describe 'Broom.Config: сканирование целей' {
    It 'Find-InstalledBrowserTarget находит кэш в профилях и учитывает EnabledById' {
        $usersRoot = Join-Path $TestDrive 'users'
        $profileRoot = Join-Path $usersRoot 'Alice'
        $cacheDir = Join-Path $profileRoot 'AppData\Local\TestBrowser\Cache\Cache_Data'
        New-Item -Path $cacheDir -ItemType Directory -Force | Out-Null
        $known = [pscustomobject]@{
            'Test Browser' = [pscustomobject]@{
                installPaths = @()
                cachePaths   = @('AppData\Local\TestBrowser\Cache\Cache_Data\*')
            }
        }
        $result = @(Find-InstalledBrowserTarget -KnownBrowsers $known -Profiles @('Alice', 'Bob') -UsersRoot $usersRoot -EnabledById @{ 'browser:test-browser' = $false })
        $result.Count | Should -Be 1
        $result[0].id | Should -Be 'browser:test-browser'
        $result[0].group | Should -Be 'browsers'
        $result[0].enabled | Should -BeFalse
        $result[0].paths | Should -Contain (Join-Path $cacheDir '*')
    }

    It 'Get-TempTarget находит пользовательский Temp по UsersRoot' {
        $usersRoot = Join-Path $TestDrive 'temp-users'
        $tempDir = Join-Path $usersRoot 'Alice\AppData\Local\Temp'
        New-Item -Path $tempDir -ItemType Directory -Force | Out-Null
        $targets = @(Get-TempTarget -Profiles @('Alice', 'Bob') -UsersRoot $usersRoot -EnabledById @{ 'temp:user' = $false })
        $userTarget = @($targets | Where-Object { $_.id -eq 'temp:user' })
        $userTarget.Count | Should -Be 1
        $userTarget[0].enabled | Should -BeFalse
        $userTarget[0].paths | Should -Contain (Join-Path $tempDir '*')
    }

    It 'Get-RecycleBinTarget получает диски через CIM и учитывает EnabledById' {
        Mock -CommandName Get-CimInstance -ModuleName Broom.Config {
            @([pscustomobject]@{ DeviceID = 'C:' }, [pscustomobject]@{ DeviceID = 'D:' })
        }
        $target = Get-RecycleBinTarget -EnabledById @{ recyclebin = $false }
        $target.id | Should -Be 'recyclebin'
        $target.kind | Should -Be 'recyclebin'
        $target.enabled | Should -BeFalse
        $target.drives | Should -Contain 'C:'
        $target.drives | Should -Contain 'D:'
    }

    It 'Get-BroomTarget сохраняет пользовательские цели и состояние enabled' {
        $usersRoot = Join-Path $TestDrive 'merge-users'
        $profileRoot = Join-Path $usersRoot 'Alice'
        $cacheDir = Join-Path $profileRoot 'AppData\Local\TestBrowser\Cache\Cache_Data'
        New-Item -Path $cacheDir -ItemType Directory -Force | Out-Null
        $config = [pscustomobject]@{
            knownBrowsers = [pscustomobject]@{
                'Test Browser' = [pscustomobject]@{
                    installPaths = @()
                    cachePaths   = @('AppData\Local\TestBrowser\Cache\Cache_Data\*')
                }
            }
            targets = @()
        }
        $previous = @(
            [pscustomobject]@{ id = 'custom:keep'; group = 'custom'; kind = 'folder'; name = 'Keep'; enabled = $true; custom = $true; paths = @('C:\keep\*') },
            [pscustomobject]@{ id = 'browser:test-browser'; group = 'browsers'; kind = 'browser'; name = 'Test Browser'; enabled = $false; custom = $false; paths = @('C:\old\*') }
        )
        Mock -CommandName Get-CimInstance -ModuleName Broom.Config {
            @([pscustomobject]@{ DeviceID = 'C:' })
        }
        $targets = @(Get-BroomTarget -Config $config -Profiles @('Alice') -PreviousTargets $previous -UsersRoot $usersRoot)
        @($targets | Where-Object { $_.id -eq 'custom:keep' }).Count | Should -Be 1
        $browserTarget = @($targets | Where-Object { $_.id -eq 'browser:test-browser' })
        $browserTarget.Count | Should -Be 1
        $browserTarget[0].enabled | Should -BeFalse
        @($targets | Where-Object { $_.id -eq 'recyclebin' }).Count | Should -Be 1
    }

    It 'Update-BroomTarget обновляет targets и scannedAt' {
        $config = [pscustomobject]@{ targets = @(); scannedAt = $null; knownBrowsers = [pscustomobject]@{} }
        Mock -CommandName Get-BroomTarget -ModuleName Broom.Config {
            @([pscustomobject]@{ id = 'recyclebin'; group = 'recyclebin'; kind = 'recyclebin'; name = 'Корзина'; enabled = $true; custom = $false; drives = @('C:') })
        }
        Update-BroomTarget -Config $config -Profiles @()
        @($config.targets).Count | Should -Be 1
        $config.scannedAt | Should -Not -BeNullOrEmpty
    }

    It 'Get-EnabledTarget фильтрует по enabled и группам' {
        $config = [pscustomobject]@{
            targets = @(
                [pscustomobject]@{ id = 'b1'; group = 'browsers'; enabled = $true },
                [pscustomobject]@{ id = 'b2'; group = 'browsers'; enabled = $false },
                [pscustomobject]@{ id = 't1'; group = 'temp'; enabled = $true },
                [pscustomobject]@{ id = 'c1'; group = 'custom'; enabled = $true }
            )
        }
        $browsers = @(Get-EnabledTarget -Config $config -Groups @('browsers'))
        $browsers.Count | Should -Be 1
        $browsers[0].id | Should -Be 'b1'
        @(Get-EnabledTarget -Config $config -Groups @('temp', 'custom')).Count | Should -Be 2
        @(Get-EnabledTarget -Config $config).Count | Should -Be 3
    }
}
