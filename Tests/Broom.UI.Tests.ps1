BeforeAll {
    $RepoRoot = Split-Path -Path $PSScriptRoot -Parent
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Core.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Config.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.UI.psm1') -Force
}

Describe 'Broom.UI: Show-ConfigCheck' {
    It 'возвращает true для корректного конфига' {
        $templatePath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'
        (Show-ConfigCheck -Path $templatePath 6>$null) | Should -BeTrue
    }

    It 'возвращает false для конфига с ошибками' {
        $path = Join-Path $TestDrive 'bad.json'
        Set-Content -LiteralPath $path -Value '{"version":2,"knownBrowsers":{},"targets":[]}' -Encoding UTF8
        (Show-ConfigCheck -Path $path 6>$null) | Should -BeFalse
    }
}

Describe 'Broom.UI: Get-MenuChoice' {
    It 'возвращает режим 1' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '1' }
        (Get-MenuChoice 6>$null) | Should -Be 1
    }

    It 'возвращает режим 4 (проверка конфига)' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '4' }
        (Get-MenuChoice 6>$null) | Should -Be 4
    }

    It 'возвращает 0 для выхода' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '5' }
        (Get-MenuChoice 6>$null) | Should -Be 0
    }

    It 'возвращает 0 при неверном вводе' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '9' }
        (Get-MenuChoice 6>$null) | Should -Be 0
    }
}

Describe 'Broom.UI: Read-BroomList' {
    It 'разбивает ввод по ; и обрезает пробелы' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { ' C:\a\* ; C:\b\* ' }
        $result = @(Read-BroomList -Prompt 'paths' 6>$null)
        $result.Count | Should -Be 2
        $result[0] | Should -Be 'C:\a\*'
        $result[1] | Should -Be 'C:\b\*'
    }

    It 'возвращает текущие значения при пустом вводе' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '' }
        $result = @(Read-BroomList -Prompt 'paths' -Current @('C:\keep\*') 6>$null)
        $result.Count | Should -Be 1
        $result[0] | Should -Be 'C:\keep\*'
    }
}

Describe 'Broom.UI: Read-BroomDrive' {
    It 'нормализует буквы дисков' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { 'c, d:' }
        $result = @(Read-BroomDrive 6>$null)
        $result.Count | Should -Be 2
        $result | Should -Contain 'C:'
        $result | Should -Contain 'D:'
    }

    It 'возвращает пустой массив для all' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { 'all' }
        $result = @(Read-BroomDrive 6>$null)
        $result.Count | Should -Be 0
    }

    It 'оставляет текущие диски при пустом вводе' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '' }
        $result = @(Read-BroomDrive -Current @('C:') 6>$null)
        $result.Count | Should -Be 1
        $result[0] | Should -Be 'C:'
    }

    It 'игнорирует некорректные значения' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { 'ZZ; C:' }
        $result = @(Read-BroomDrive 6>$null)
        $result.Count | Should -Be 1
        $result[0] | Should -Be 'C:'
    }
}

Describe 'Broom.UI: выбор элементов' {
    BeforeEach {
        $script:Config = [pscustomobject]@{
            knownBrowsers = [pscustomobject]@{
                First  = [pscustomobject]@{ installPaths = @(); cachePaths = @('a\*') }
                Second = [pscustomobject]@{ installPaths = @(); cachePaths = @('b\*') }
            }
            targets = @(
                [pscustomobject]@{ id = 'browser:first'; group = 'browsers'; kind = 'browser'; name = 'First'; enabled = $true; custom = $false; paths = @('C:\a\*') },
                [pscustomobject]@{ id = 'custom:second'; group = 'custom'; kind = 'folder'; name = 'Second'; enabled = $true; custom = $true; paths = @('C:\b\*') }
            )
        }
    }

    It 'Select-BroomTarget возвращает выбранную цель' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '2' }
        $target = Select-BroomTarget -Config $script:Config 6>$null
        $target.id | Should -Be 'custom:second'
    }

    It 'Select-BroomTarget с -CustomOnly выбирает только пользовательскую' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '1' }
        $target = Select-BroomTarget -Config $script:Config -CustomOnly 6>$null
        $target.id | Should -Be 'custom:second'
    }

    It 'Select-BroomTarget возвращает null при отмене' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '0' }
        (Select-BroomTarget -Config $script:Config 6>$null) | Should -Be $null
    }

    It 'Select-KnownBrowser возвращает имя выбранного браузера' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '2' }
        (Select-KnownBrowser -Config $script:Config 6>$null) | Should -Be 'Second'
    }

    It 'Select-KnownBrowser возвращает null при отмене' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '0' }
        (Select-KnownBrowser -Config $script:Config 6>$null) | Should -Be $null
    }
}

Describe 'Broom.UI: Show-BroomConfig' {
    It 'выводит известные браузеры и цели' {
        $config = [pscustomobject]@{
            version = 1
            scannedAt = $null
            knownBrowsers = [pscustomobject]@{
                'Test Browser' = [pscustomobject]@{ installPaths = @('C:\b\browser.exe'); cachePaths = @('Cache\*') }
            }
            targets = @(
                [pscustomobject]@{ id = 'browser:test-browser'; group = 'browsers'; kind = 'browser'; name = 'Test Browser'; enabled = $true; custom = $false; paths = @('C:\cache\*') }
            )
        }
        $output = Show-BroomConfig -Config $config 6>&1 | Out-String
        $output | Should -Match 'Test Browser'
        $output | Should -Match 'browser:test-browser'
        $output | Should -Match 'C:\\cache'
    }
}

Describe 'Broom.UI: Show-ConfigureMenu и Show-KnownBrowserMenu' {
    BeforeEach {
        $script:ConfigPath = Join-Path $TestDrive 'broom.config.json'
        $script:Context = New-BroomContext -ConfigPath $script:ConfigPath -LogPath (Join-Path $TestDrive 'broom.log')
        $script:Context.Config = [pscustomobject][ordered]@{
            version = 1
            scannedAt = $null
            knownBrowsers = [pscustomobject][ordered]@{
                'Test Browser' = [pscustomobject][ordered]@{ installPaths = @(); cachePaths = @('AppData\Local\Test\Cache\*') }
            }
            targets = @(
                [pscustomobject][ordered]@{ id = 'browser:test-browser'; group = 'browsers'; kind = 'browser'; name = 'Test Browser'; enabled = $true; custom = $false; paths = @('C:\cache\*') }
            )
        }
        Write-BroomConfig -Config $script:Context.Config -Path $script:ConfigPath
    }

    It 'сохраняет конфиг при выходе (пункт 0)' {
        Mock -CommandName Read-Host -ModuleName Broom.UI { '0' }
        Show-ConfigureMenu -Context $script:Context 6>$null
        $saved = Read-BroomConfig -Path $script:ConfigPath
        $saved.version | Should -Be 1
        @($saved.targets).Count | Should -Be 1
    }

    It 'переключает enabled цели (пункт 2)' {
        $answers = [System.Collections.Generic.Queue[string]]::new()
        $answers.Enqueue('2')
        $answers.Enqueue('1')
        $answers.Enqueue('0')
        $mockWith = { $answers.Dequeue() }.GetNewClosure()
        Mock -CommandName Read-Host -ModuleName Broom.UI -MockWith $mockWith
        Show-ConfigureMenu -Context $script:Context 6>$null
        $script:Context.Config.targets[0].enabled | Should -BeFalse
        $saved = Read-BroomConfig -Path $script:ConfigPath
        $saved.targets[0].enabled | Should -BeFalse
    }

    It 'добавляет пользовательскую папку (пункт 5)' {
        $answers = [System.Collections.Generic.Queue[string]]::new()
        $answers.Enqueue('5')
        $answers.Enqueue('My cache')
        $answers.Enqueue('C:\temp\my\*')
        $answers.Enqueue('0')
        $mockWith = { $answers.Dequeue() }.GetNewClosure()
        Mock -CommandName Read-Host -ModuleName Broom.UI -MockWith $mockWith
        Show-ConfigureMenu -Context $script:Context 6>$null
        $saved = Read-BroomConfig -Path $script:ConfigPath
        $custom = @($saved.targets | Where-Object { $_.id -eq 'custom:my-cache' })
        $custom.Count | Should -Be 1
        $custom[0].group | Should -Be 'custom'
        $custom[0].custom | Should -BeTrue
        $custom[0].paths | Should -Contain 'C:\temp\my\*'
    }

    It 'добавляет браузер в knownBrowsers (пункт 2 подменю)' {
        $answers = [System.Collections.Generic.Queue[string]]::new()
        $answers.Enqueue('2')
        $answers.Enqueue('New Browser')
        $answers.Enqueue('')
        $answers.Enqueue('AppData\Local\New\Cache\*')
        $answers.Enqueue('0')
        $mockWith = { $answers.Dequeue() }.GetNewClosure()
        Mock -CommandName Read-Host -ModuleName Broom.UI -MockWith $mockWith
        Show-KnownBrowserMenu -Context $script:Context 6>$null
        $saved = Read-BroomConfig -Path $script:ConfigPath
        ($saved.knownBrowsers.PSObject.Properties.Name -contains 'New Browser') | Should -BeTrue
        $saved.knownBrowsers.'New Browser'.cachePaths | Should -Contain 'AppData\Local\New\Cache\*'
    }
}
