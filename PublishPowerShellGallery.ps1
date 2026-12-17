<#
.SYNOPSIS
    Публикует Broom.ps1 в PowerShell Gallery.

.DESCRIPTION
    Использует Publish-PSResource (модуль Microsoft.PowerShell.PSResourceGet, PowerShell 7).
    Старый Publish-Script из PowerShellGet v1 устарел и не поддерживается.

    Ключ API берётся из файла .env рядом со скриптом (переменная PSGALLERY_API_KEY)
    или из переменной окружения с тем же именем. Файл .env в репозиторий не попадает.

    Модули из папки Modules объединяются с Broom.ps1 в один скрипт перед публикацией:
    Publish-PSResource упаковывает только .ps1, поэтому скрипт публикуется автономным.

    Ограничение: для публикации требуется валидный .VERSION (System.Version, например 0.29.4).

.PARAMETER EnvFile
    Путь к файлу с ключом. По умолчанию .env рядом со скриптом.

.PARAMETER Repository
    Имя репозитория, куда публикуется пакет. По умолчанию PSGallery.

.PARAMETER CheckOnly
    Только проверить ключ и метаданные, без публикации.
#>
#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$EnvFile,
    [string]$Repository = 'PSGallery',
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command Publish-PSResource -ErrorAction SilentlyContinue)) {
    throw 'Не найден Publish-PSResource. Установите модуль: Install-Module Microsoft.PowerShell.PSResourceGet -Scope CurrentUser'
}

function Get-EnvValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Key
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    foreach ($Line in Get-Content -LiteralPath $Path) {
        $Trimmed = $Line.Trim()
        if (-not $Trimmed -or $Trimmed.StartsWith('#')) { continue }
        $Index = $Trimmed.IndexOf('=')
        if ($Index -lt 1) { continue }
        if ($Trimmed.Substring(0, $Index).Trim() -ne $Key) { continue }
        return $Trimmed.Substring($Index + 1).Trim().Trim('"', "'")
    }
    return $null
}

if (-not $EnvFile) { $EnvFile = Join-Path $PSScriptRoot '.env' }

$ApiKey = Get-EnvValue -Path $EnvFile -Key 'PSGALLERY_API_KEY'
if (-not $ApiKey) { $ApiKey = $env:PSGALLERY_API_KEY }
if (-not $ApiKey) {
    throw "Ключ PSGALLERY_API_KEY не найден: заполните '$EnvFile' или задайте переменную окружения PSGALLERY_API_KEY."
}

$ScriptPath = Join-Path $PSScriptRoot 'Broom.ps1'
if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
    throw "Не найден скрипт для публикации: $ScriptPath"
}

$Info = Test-ScriptFileInfo -Path $ScriptPath
Write-Output "Скрипт: $ScriptPath"
Write-Output "Версия: $($Info.Version)"
Write-Output "Репозиторий: $Repository"

. (Join-Path $PSScriptRoot 'Build\New-BroomBundle.ps1')

$BuildDir = Join-Path ([System.IO.Path]::GetTempPath()) ('Broom-publish-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
try {
    $BundledPath = Join-Path $BuildDir 'Broom.ps1'
    New-BroomBundle -SourceRoot $PSScriptRoot -OutputPath $BundledPath | Out-Null
    $BundledInfo = Test-ScriptFileInfo -Path $BundledPath
    Write-Output "Объединённый скрипт: $BundledPath (версия $($BundledInfo.Version))"

    if ($CheckOnly) {
        Write-Output "Проверка пройдена, публикация пропущена (-CheckOnly)."
        return
    }

    Publish-PSResource -Path $BundledPath -ApiKey $ApiKey -Repository $Repository
}
finally {
    Remove-Item -LiteralPath $BuildDir -Recurse -Force -ErrorAction SilentlyContinue
}
