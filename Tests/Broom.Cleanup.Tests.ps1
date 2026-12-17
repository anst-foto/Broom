BeforeAll {
    $RepoRoot = Split-Path -Path $PSScriptRoot -Parent
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Core.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Config.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.UI.psm1') -Force
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Cleanup.psm1') -Force
}

Describe 'Broom.Cleanup: Remove-Target' {
    It 'удаляет файлы по маске и считает удалённые объекты' {
        $dir = Join-Path $TestDrive 'wild'
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'a.txt') -Value 'a'
        Set-Content -LiteralPath (Join-Path $dir 'b.txt') -Value 'b'
        $context = New-BroomContext -LogPath (Join-Path $TestDrive 'cleanup.log')
        Remove-Target -Context $context -Path (Join-Path $dir '*')
        (Test-Path -LiteralPath (Join-Path $dir 'a.txt')) | Should -BeFalse
        (Test-Path -LiteralPath (Join-Path $dir 'b.txt')) | Should -BeFalse
        $context.DeleteCount | Should -Be 2
    }

    It 'удаляет каталог по точному пути' {
        $dir = Join-Path $TestDrive 'exact'
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'file.txt') -Value 'x'
        $context = New-BroomContext -LogPath ''
        Remove-Target -Context $context -Path $dir
        (Test-Path -LiteralPath $dir) | Should -BeFalse
        $context.DeleteCount | Should -Be 1
    }

    It 'при -WhatIf ничего не удаляет' {
        $dir = Join-Path $TestDrive 'whatif'
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'a.txt') -Value 'a'
        $context = New-BroomContext -LogPath ''
        Remove-Target -Context $context -Path (Join-Path $dir '*') -WhatIf 6>$null
        (Test-Path -LiteralPath (Join-Path $dir 'a.txt')) | Should -BeTrue
        $context.DeleteCount | Should -Be 0
    }

    It 'записывает ошибку удаления в ErrorLog' {
        $dir = Join-Path $TestDrive 'denied'
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'a.txt') -Value 'a'
        $context = New-BroomContext -LogPath ''
        Mock -CommandName Remove-Item -ModuleName Broom.Cleanup { throw 'Access denied' }
        Remove-Target -Context $context -Path (Join-Path $dir '*')
        $context.DeleteCount | Should -Be 0
        $context.ErrorLog.Count | Should -Be 1
        $context.ErrorLog[0] | Should -Match 'Access denied'
    }
}

Describe 'Broom.Cleanup: Clear-Target и обёртки групп' {
    It 'очищает только включённые цели указанной группы' {
        $root = Join-Path $TestDrive 'grouped'
        $browserDir = Join-Path $root 'browser'
        $customDir = Join-Path $root 'custom'
        New-Item -Path $browserDir -ItemType Directory -Force | Out-Null
        New-Item -Path $customDir -ItemType Directory -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $browserDir 'a.txt') -Value 'a'
        Set-Content -LiteralPath (Join-Path $customDir 'b.txt') -Value 'b'
        $context = New-BroomContext -LogPath ''
        $context.Config = [pscustomobject]@{
            targets = @(
                [pscustomobject]@{ id = 'browser:test'; group = 'browsers'; kind = 'browser'; name = 'Test'; enabled = $true; custom = $false; paths = @((Join-Path $browserDir '*')) },
                [pscustomobject]@{ id = 'custom:off'; group = 'custom'; kind = 'folder'; name = 'Off'; enabled = $false; custom = $true; paths = @((Join-Path $customDir '*')) },
                [pscustomobject]@{ id = 'recyclebin'; group = 'recyclebin'; kind = 'recyclebin'; name = 'Корзина'; enabled = $true; custom = $false; drives = @('C:') }
            )
        }
        Clear-Target -Context $context -Groups @('browsers') 6>$null
        (Test-Path -LiteralPath (Join-Path $browserDir 'a.txt')) | Should -BeFalse
        (Test-Path -LiteralPath (Join-Path $customDir 'b.txt')) | Should -BeTrue
        $context.DeleteCount | Should -Be 1
    }

    It 'Clear-BrowserCache вызывает очистку группы browsers' {
        $context = New-BroomContext -LogPath ''
        Mock -CommandName Clear-Target -ModuleName Broom.Cleanup {}
        Clear-BrowserCache -Context $context
        Should -Invoke -CommandName Clear-Target -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $Groups -contains 'browsers' }
    }

    It 'Clear-TempContent вызывает очистку группы temp' {
        $context = New-BroomContext -LogPath ''
        Mock -CommandName Clear-Target -ModuleName Broom.Cleanup {}
        Clear-TempContent -Context $context
        Should -Invoke -CommandName Clear-Target -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $Groups -contains 'temp' }
    }

    It 'Clear-CustomContent вызывает очистку группы custom' {
        $context = New-BroomContext -LogPath ''
        Mock -CommandName Clear-Target -ModuleName Broom.Cleanup {}
        Clear-CustomContent -Context $context
        Should -Invoke -CommandName Clear-Target -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $Groups -contains 'custom' }
    }
}

Describe 'Broom.Cleanup: Clear-RecycleBinContent' {
    BeforeEach {
        $script:Context = New-BroomContext -LogPath ''
        $script:Context.Config = [pscustomobject]@{
            targets = @(
                [pscustomobject]@{ id = 'recyclebin'; group = 'recyclebin'; kind = 'recyclebin'; name = 'Корзина'; enabled = $true; custom = $false; drives = @('C:', 'D:') }
            )
        }
    }

    It 'очищает Корзину на дисках из конфига' {
        Mock -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup {}
        Clear-RecycleBinContent -Context $script:Context 6>$null
        Should -Invoke -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $DriveLetter -eq 'C' }
        Should -Invoke -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $DriveLetter -eq 'D' }
    }

    It 'при -WhatIf не вызывает Clear-RecycleBin' {
        Mock -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup {}
        Clear-RecycleBinContent -Context $script:Context -WhatIf 6>$null
        Should -Invoke -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup -Times 0
    }

    It 'логирует некорректную букву диска и продолжает работу' {
        $script:Context.Config.targets[0].drives = @('ZZ', 'C:')
        Mock -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup {}
        Clear-RecycleBinContent -Context $script:Context 6>$null
        $script:Context.ErrorLog.Count | Should -Be 1
        $script:Context.ErrorLog[0] | Should -Match 'некорректная буква диска'
        Should -Invoke -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $DriveLetter -eq 'C' }
    }

    It 'при пустом списке дисков перечисляет фиксированные диски через CIM' {
        $script:Context.Config.targets[0].drives = @()
        Mock -CommandName Get-CimInstance -ModuleName Broom.Cleanup {
            @([pscustomobject]@{ DeviceID = 'E:' })
        }
        Mock -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup {}
        Clear-RecycleBinContent -Context $script:Context 6>$null
        Should -Invoke -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup -Times 1 -Exactly -ParameterFilter { $DriveLetter -eq 'E' }
    }

    It 'логирует ошибку Clear-RecycleBin' {
        Mock -CommandName Clear-RecycleBin -ModuleName Broom.Cleanup { throw 'busy' }
        Clear-RecycleBinContent -Context $script:Context 6>$null
        $script:Context.ErrorLog.Count | Should -Be 2
        $script:Context.ErrorLog[0] | Should -Match 'busy'
    }
}
