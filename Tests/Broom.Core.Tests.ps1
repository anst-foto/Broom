BeforeAll {
    $RepoRoot = Split-Path -Path $PSScriptRoot -Parent
    Import-Module (Join-Path $RepoRoot 'Modules/Broom.Core.psm1') -Force
}

Describe 'Broom.Core: контекст и логирование' {
    It 'New-BroomContext создаёт контекст с ожидаемыми полями' {
        $context = New-BroomContext -LogPath 'C:\temp\broom.log' -ConfigPath 'C:\temp\broom.config.json' -TemplateConfigPath 'C:\temp\template.json' -UsersRoot 'C:\Users'
        $context.LogPath | Should -Be 'C:\temp\broom.log'
        $context.ConfigPath | Should -Be 'C:\temp\broom.config.json'
        $context.TemplateConfigPath | Should -Be 'C:\temp\template.json'
        $context.UsersRoot | Should -Be 'C:\Users'
        @($context.Profiles).Count | Should -Be 0
        $context.DeleteCount | Should -Be 0
        $context.Config | Should -Be $null
        ($context.ErrorLog -is [System.Collections.Generic.List[string]]) | Should -BeTrue
    }

    It 'New-BroomContext подставляет пути по умолчанию' {
        $context = New-BroomContext
        $context.LogPath | Should -Match 'Broom\\broom\.log$'
        $context.ConfigPath | Should -Match 'Broom\\broom\.config\.json$'
        $context.TemplateConfigPath | Should -Match 'broom\.config\.json$'
    }

    It 'Write-LogLine добавляет сообщение в ErrorLog и файл журнала' {
        $logPath = Join-Path $TestDrive 'logs\broom.log'
        $context = New-BroomContext -LogPath $logPath
        Write-LogLine -Context $context -Message 'ошибка удаления'
        $context.ErrorLog.Count | Should -Be 1
        $context.ErrorLog[0] | Should -Be 'ошибка удаления'
        (Test-Path -LiteralPath $logPath) | Should -BeTrue
        Get-Content -LiteralPath $logPath -Raw | Should -Match 'ошибка удаления'
    }

    It 'Write-LogLine без LogPath не создаёт файл, но пишет в ErrorLog' {
        $context = New-BroomContext -LogPath ''
        Write-LogLine -Context $context -Message 'без файла'
        $context.ErrorLog.Count | Should -Be 1
        $context.ErrorLog[0] | Should -Be 'без файла'
    }

    It 'Test-BroomProperty проверяет наличие свойства' {
        $object = [pscustomobject]@{ id = 1 }
        (Test-BroomProperty -Object $object -Name 'id') | Should -BeTrue
        (Test-BroomProperty -Object $object -Name 'missing') | Should -BeFalse
        (Test-BroomProperty -Object $null -Name 'id') | Should -BeFalse
    }

    It 'Test-Administrator возвращает логическое значение' {
        ((Test-Administrator) -is [bool]) | Should -BeTrue
    }
}

Describe 'Broom.Core: Get-UserProfile' {
    It 'возвращает имена обычных профилей и признак успеха' {
        Mock -CommandName Get-CimInstance -ModuleName Broom.Core {
            @(
                [pscustomobject]@{ Special = $false; LocalPath = 'C:\Users\Alice' },
                [pscustomobject]@{ Special = $true; LocalPath = 'C:\Users\Default' },
                [pscustomobject]@{ Special = $false; LocalPath = 'C:\Users\Bob' }
            )
        }
        $info = Get-UserProfile
        $info.Success | Should -BeTrue
        $info.Names | Should -HaveCount 2
        $info.Names | Should -Contain 'Alice'
        $info.Names | Should -Contain 'Bob'
    }

    It 'возвращает Success = false без профилей' {
        Mock -CommandName Get-CimInstance -ModuleName Broom.Core { @() }
        $info = Get-UserProfile
        $info.Success | Should -BeFalse
        @($info.Names).Count | Should -Be 0
    }
}
