<#
.SYNOPSIS
    Компилирует Broom.ps1 в Broom.exe с помощью PS2EXE.

.DESCRIPTION
    Использует модуль ps2exe из PowerShell Gallery (автор Markus Scholtes).
    Если модуль не установлен:
        Install-Module ps2exe -Scope CurrentUser
    Требуется .NET Framework 4.x и Windows PowerShell 5.1.

.PARAMETER OutputPath
    Куда положить собранный EXE. По умолчанию Broom.exe рядом со скриптом.

.PARAMETER InstallModule
    Разрешает автоматически установить ps2exe из PowerShell Gallery.
#>
[CmdletBinding()]
param(
    [string]$OutputPath,
    [switch]$InstallModule
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Module -ListAvailable -Name ps2exe)) {
    if (-not $InstallModule) {
        throw "Модуль ps2exe не найден. Установите его: Install-Module ps2exe -Scope CurrentUser (или запустите с -InstallModule)."
    }
    Install-Module ps2exe -Scope CurrentUser -Force -Repository PSGallery
}

if (-not $OutputPath) { $OutputPath = Join-Path $PSScriptRoot 'Broom.exe' }

Import-Module ps2exe -Force

$Version = (Get-Module ps2exe).Version
Write-Verbose "PS2EXE $Version"

$SourcePath = Join-Path $PSScriptRoot 'Broom.ps1'
$IconPath = Join-Path $PSScriptRoot 'Broom.ico'
if (-not (Test-Path -LiteralPath $SourcePath -PathType Leaf)) {
    throw "Не найден исходный скрипт: $SourcePath"
}
if (-not (Test-Path -LiteralPath $IconPath -PathType Leaf)) {
    throw "Не найдена иконка: $IconPath"
}

$Arguments = @{
    inputFile   = $SourcePath
    outputFile  = $OutputPath
    iconFile    = $IconPath
    requireAdmin = $true
    x64         = $true
    title       = 'Broom (Метла)'
    description = 'Очистка кэша браузеров и Корзины, удаление временных файлов'
    product     = 'Broom'
    copyright   = 'MIT License, Starinin Andrey (AnSt)'
}

Invoke-ps2exe @Arguments

if (-not (Test-Path -LiteralPath $OutputPath -PathType Leaf)) {
    throw "Сборка не создала файл: $OutputPath"
}

$Result = Get-Item -LiteralPath $OutputPath
Write-Output ("Собрано: {0} ({1:N1} КБ), PS2EXE {2}" -f $Result.FullName, ($Result.Length / 1KB), $Version)
