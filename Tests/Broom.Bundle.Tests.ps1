Describe 'Сборка объединённого скрипта (New-BroomBundle)' {
    BeforeAll {
        $script:RepoRoot = Split-Path -Path $PSScriptRoot -Parent
        . (Join-Path $script:RepoRoot 'Build\New-BroomBundle.ps1')
        $script:BundleDir = Join-Path $TestDrive 'bundle'
        New-Item -ItemType Directory -Path $script:BundleDir -Force | Out-Null
        $script:BundlePath = Join-Path $script:BundleDir 'Broom.ps1'
        New-BroomBundle -SourceRoot $script:RepoRoot -OutputPath $script:BundlePath | Out-Null
        $script:BundleText = Get-Content -LiteralPath $script:BundlePath -Raw -Encoding UTF8
    }

    It 'собирает скрипт без ошибок разбора' {
        $parseErrors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($script:BundlePath, [ref]$null, [ref]$parseErrors) | Out-Null
        @($parseErrors).Count | Should -Be 0
    }

    It 'включает функции всех модулей и не подключает Modules извне' {
        $script:BundleText | Should -Match 'function New-BroomContext'
        $script:BundleText | Should -Match 'function Read-BroomConfig'
        $script:BundleText | Should -Match 'function Show-ConfigureMenu'
        $script:BundleText | Should -Match 'function Remove-Target'
        $script:BundleText | Should -Match 'function Invoke-BroomApplication'
        $script:BundleText | Should -Not -Match 'Join-Path \$ModulesPath'
        $script:BundleText | Should -Not -Match 'Export-ModuleMember'
        $script:BundleText | Should -Not -Match 'Import-Module \(Join-Path \$PSScriptRoot'
    }

    It 'запускается в дочернем процессе и возвращает 0 для -About' {
        Copy-Item -LiteralPath (Join-Path $script:RepoRoot 'broom.config.json') -Destination $script:BundleDir
        Copy-Item -LiteralPath (Join-Path $script:RepoRoot 'broom.config.schema.json') -Destination $script:BundleDir
        $hostPath = (Get-Process -Id $PID).Path
        $output = & $hostPath -NoProfile -ExecutionPolicy Bypass -File $script:BundlePath -About 2>&1 | Out-String
        $exitCode = $LASTEXITCODE
        $exitCode | Should -Be 0
        $output | Should -Match 'Broom \(Метла\)'
        $output | Should -Match 'Конфиг:'
    }
}
