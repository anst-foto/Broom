Describe 'Broom.ps1: основное приложение' {
    It 'Broom.ps1 и модули разбираются без ошибок' {
        $repoRoot = Split-Path -Path $PSScriptRoot -Parent
        $scriptPath = Join-Path $repoRoot 'Broom.ps1'
        $files = @($scriptPath) + @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'Modules') -Filter '*.psm1' | ForEach-Object { $_.FullName })
        foreach ($file in $files) {
            $parseErrors = $null
            [System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$null, [ref]$parseErrors) | Out-Null
            @($parseErrors).Count | Should -Be 0 -Because $file
        }
    }

    It 'Broom.ps1 имеет корректный .VERSION' {
        $scriptPath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'Broom.ps1'
        $info = Test-ScriptFileInfo -Path $scriptPath
        ([version]$info.Version) | Should -Be ([version]'0.30.0')
    }

    It 'Broom.ps1 -About запускается в дочернем процессе и возвращает 0' {
        $scriptPath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'Broom.ps1'
        $hostPath = (Get-Process -Id $PID).Path
        $output = & $hostPath -NoProfile -ExecutionPolicy Bypass -File $scriptPath -About 2>&1 | Out-String
        $exitCode = $LASTEXITCODE
        $exitCode | Should -Be 0
        $output | Should -Match 'Broom \(Метла\)'
        $output | Should -Match 'Конфиг:'
    }
}
