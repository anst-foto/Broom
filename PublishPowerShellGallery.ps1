<#
.SYNOPSIS
    Публикует Broom.ps1 в PowerShell Gallery.

.DESCRIPTION
    Ключ NuGet берётся из файла .env рядом со скриптом (переменная PSGALLERY_API_KEY)
    или из переменной окружения с тем же именем. Файл .env в репозиторий не попадает.

.PARAMETER EnvFile
    Путь к файлу с ключом. По умолчанию .env рядом со скриптом.

.PARAMETER CheckOnly
    Только проверить ключ и PSScriptInfo, без публикации.
#>
[CmdletBinding()]
param(
    [string]$EnvFile = (Join-Path $PSScriptRoot '.env'),
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'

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

if ($CheckOnly) {
    Write-Output "Проверка пройдена, публикация пропущена (-CheckOnly)."
    return
}

Publish-Script -Path $ScriptPath -NuGetApiKey $ApiKey
