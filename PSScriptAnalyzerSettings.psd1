@{
    Severity = @('Error', 'Warning')

    ExcludeRules = @(
        # Меню и отчёты — интерактивный консольный вывод по замыслу.
        'PSAvoidUsingWriteHost'
    )

    Rules = @{
        PSUseCompatibleSyntax = @{
            Enable = $true
            TargetVersions = @('5.1', '7.0')
        }
    }
}
