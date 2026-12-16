$script:DefaultLogPath = Join-Path (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom') 'broom.log'
$script:DefaultConfigPath = Join-Path (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom') 'broom.config.json'
$script:DefaultTemplateConfigPath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) 'broom.config.json'

Function New-BroomContext {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Создаётся только объект контекста в памяти')]
    param(
        [string]$LogPath = $script:DefaultLogPath,
        [string]$ConfigPath = $script:DefaultConfigPath,
        [string]$TemplateConfigPath = $script:DefaultTemplateConfigPath,
        [string]$UsersRoot = 'C:\Users'
    )
    return [pscustomobject][ordered]@{
        LogPath            = $LogPath
        ConfigPath         = $ConfigPath
        TemplateConfigPath = $TemplateConfigPath
        UsersRoot          = $UsersRoot
        Profiles           = @()
        Config             = $null
        ErrorLog           = [System.Collections.Generic.List[string]]::new()
        DeleteCount        = 0
    }
}

Function Write-LogLine {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][string]$Message
    )
    $Context.ErrorLog.Add($Message)
    Write-Verbose $Message
    if ($Context.LogPath) {
        $Dir = Split-Path -Path $Context.LogPath -Parent
        if ($Dir -and -not (Test-Path -LiteralPath $Dir)) {
            New-Item -Path $Dir -ItemType Directory -Force | Out-Null
        }
        Add-Content -LiteralPath $Context.LogPath -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $Message" -Encoding UTF8
    }
}

Function Test-BroomProperty {
    param([Parameter(Mandatory)][AllowNull()]$Object, [Parameter(Mandatory)][string]$Name)
    return ($null -ne $Object -and $Object.PSObject.Properties.Name -contains $Name)
}

Function Get-UserProfile {
    $Profiles = @(Get-CimInstance -ClassName Win32_UserProfile -ErrorAction SilentlyContinue |
        Where-Object { $_.Special -eq $false -and $_.LocalPath } |
        ForEach-Object { Split-Path -Path ($_.LocalPath -replace '\\', '\\') -Leaf })
    return [pscustomobject]@{
        Names   = $Profiles
        Success = ($Profiles.Count -gt 0)
    }
}

Function Test-Administrator {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

Export-ModuleMember -Function @(
    'New-BroomContext',
    'Write-LogLine',
    'Test-BroomProperty',
    'Get-UserProfile',
    'Test-Administrator'
)
