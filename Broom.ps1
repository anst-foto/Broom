<#PSScriptInfo

.VERSION 0.30.0

.GUID 1b158786-70ac-433f-b3f3-87b9e1baac75

.AUTHOR An.St.

.COPYRIGHT © Starinin Andrey (AnSt), 2017; © Автономное учреждение Воронежской области 'Многофункциональный центр предоставления государственных и муниципальных услуг', 2017

.LICENSE MIT License

.LICENSEURI https://github.com/anst-foto/Broom/blob/master/LICENSE

.PROJECTURI https://github.com/anst-foto/Broom

.RELEASENOTES
v0.30.0:  Цели очистки и список браузеров вынесены в broom.config.json, сканирование
          установленных браузеров и Temp, режимы -Configure/-Rescan/-ValidateConfig,
          код разделён на модули, автотесты Pester 5, исправления масок, -WhatIf
          и полной очистки.
        Код разделён на модули Modules\Broom.*.psm1, добавлены автотесты Pester.
v0.29.4:  Коды возврата, проверка прав администратора, обработка ошибок без потери
          информации, очистка Корзины через Clear-RecycleBin, локальные диски через CIM,
          актуальные пути кэшей браузеров, единый разбор списка пользователей.
v0.29.3_update_4:  Добавление очистки браузеров Edge, Edge SxS. Очистка логов Windows (удалено в 0.29.4).
v0.29.3_update_3:  Добавление очистки vivaldi
v0.29.3_update_2:  Добавил пару временных папок и логи
v0.29.3_update_1:  Добавление очистки Cent Browser

    Основной код:
v0.29.3:  Добавление функций вывода сообщений
v0.28.1:  Удаление внешнего модуля (Broom_Module.psm1), корректировка меню
v0.27.1:  Добавление очистки папки "Загрузки" (удалено в 0.29.4)
v0.26.1:  Изменения в очистке кэша браузеров
v0.25.1:  Отказ от логгирования
v0.25:    Добавление обработки ошибок (Try/Catch; блоки Finally в коде отсутствуют)
v0.24:    Добавление выбора способа вывода информации: на экран или в файл
v0.23:    Отказ от модульной структуры (из-за проблем с запуском EXE-файла)
v0.22:    Изменение выводимой информации
v0.21:    Перенос функций во внешний модуль (Broom_Module.psm1)
v0.20:    Отказ от alias cmdlet
v0.19:    Изменение выводимой информации
v0.18:    Добавлено логирование сообщений в файл
v0.17:    Компиляция в EXE-файл PS2EXE-GUI v0.5.0.6 by Ingo Karstein, reworked and GUI support by Markus Scholtes
v0.16:    Добавление PSScriptInfo
v0.15:    Переработана выводимая информация для пользователя
v0.14:    Переработка алгоритма удаления Корзины
v0.13:    Переименование проекта, изменение иконки
v0.12:    Добавление информации о лицензии (MIT License)
v0.11:    Очистка Корзины на старых системах
v0.10:    Добавление меню режимов очистки
v0.9:     Добавление удаления файла со списком пользователей
v0.8:     Переделана функция по очистке Корзины
v0.7:     Добавлена очистка Яндекс.Браузер, Opera
v0.6:     Предупреждение о закрытие браузеров
v0.5:     Использование функций
v0.4:     Очистка Корзины на старых системах
v0.3:     Ожидание нажатия пользователя
v0.2:     Очистка временных файлов пользователя
v0.1:     Создание скрипта

#>

<#
.SYNOPSIS
 Очистка кэша браузеров и Корзины, удаление временных файлов.

.DESCRIPTION
 Скрипт очищает кэши браузеров и другие цели очистки, перечисленные в конфиге
 (%LOCALAPPDATA%\Broom\broom.config.json), очищает Корзину Windows и удаляет временные
 файлы. Список известных браузеров и пути кэша берутся только из конфига.
 При первом запуске рабочий конфиг создаётся из шаблона broom.config.json рядом
 со скриптом; если шаблона нет, создаётся пустой конфиг и выводится сообщение.
 Код разделён на модули в папке Modules рядом со скриптом.
 Требуется запуск от имени администратора для очистки.
 Неудачные удаления не прерывают работу: они попадают в журнал ошибок и итоговую сводку.

.PARAMETER Mode
 Режим очистки без интерактивного меню:
 1 — только кэши браузеров;
 2 — только Корзина и временные файлы;
 3 — полная очистка.
 Если параметр не задан, показывается меню.

.PARAMETER LogPath
 Путь к журналу ошибок. По умолчанию %LOCALAPPDATA%\Broom\broom.log.
 Пустая строка отключает запись журнала.

.PARAMETER About
 Показать сведения о программе, лицензии и первоисточниках и выйти.
 Права администратора не требуются.

.PARAMETER Configure
 Открыть меню настройки конфига (цели очистки, известные браузеры, пути) и выйти.
 Права администратора не требуются.

.PARAMETER Rescan
 Пересканировать установленные браузеры и Temp-папки по knownBrowsers из конфига,
 обновить автоцели (пользовательские цели сохраняются) и выйти.

.PARAMETER ValidateConfig
 Проверить конфиг на соответствие broom.config.schema.json и выйти.
 Код возврата 0 — конфиг корректен, 1 — есть ошибки.
 Права администратора не требуются.

.PARAMETER WhatIf
 Сухой прогон: показывает, что было бы удалено, ничего не удаляя.

.EXAMPLE
 .\Broom.ps1 -Mode 1 -WhatIf
 Показать, какие файлы кэша браузеров будут удалены, без удаления.

.EXAMPLE
 .\Broom.ps1 -Mode 3 -LogPath C:\Logs\broom.log
 Полная очистка с записью неудач в отдельный журнал.

.EXAMPLE
 .\Broom.ps1 -About
 Показать сведения о программе, лицензии и первоисточниках.

.EXAMPLE
 .\Broom.ps1 -Configure
 Настроить цели очистки и список известных браузеров.

.EXAMPLE
 .\Broom.ps1 -Rescan
 Пересканировать установленные браузеры и Temp-папки.

.EXAMPLE
 .\Broom.ps1 -ValidateConfig
 Проверить конфиг и выйти.

.NOTES
 Broom (Метла)
 Очистка кэша браузеров и Корзины, удаление временных файлов.
 MIT License.

 Конфиг: %LOCALAPPDATA%\Broom\broom.config.json
 Шаблон конфига: broom.config.json рядом со скриптом
 Схема конфига: broom.config.schema.json рядом со скриптом
 Модули: Modules\Broom.Core.psm1, Broom.Config.psm1, Broom.Cleanup.psm1, Broom.UI.psm1, Broom.App.psm1

 Первоначальный код: Lee Bhogal, Paradise Computing Ltd, 2014 - https://github.com/lemtek/Powershell
 Обновления: Vlodko Dmitry (ZiTLi), 2020.
 Сборка EXE: модуль PS2EXE (Markus Scholtes) из PowerShell Gallery.

 Журнал ошибок по умолчанию: %LOCALAPPDATA%\Broom\broom.log
 Коды возврата: 0 - без ошибок, 2 - были неудачные удаления,
                1 - ошибка (нет прав, не удалось получить список пользователей,
                конфиг отсутствует/пуст/невалиден).
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet(1, 2, 3)]
    [int]$Mode,
    [switch]$About,
    [switch]$Configure,
    [switch]$Rescan,
    [switch]$ValidateConfig,
    [string]$LogPath = (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Broom\broom.log')
)

#Requires -Version 5.1

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$ModulesPath = Join-Path $PSScriptRoot 'Modules'
Import-Module (Join-Path $ModulesPath 'Broom.Core.psm1') -ErrorAction Stop
Import-Module (Join-Path $ModulesPath 'Broom.Config.psm1') -ErrorAction Stop
Import-Module (Join-Path $ModulesPath 'Broom.UI.psm1') -ErrorAction Stop
Import-Module (Join-Path $ModulesPath 'Broom.Cleanup.psm1') -ErrorAction Stop
Import-Module (Join-Path $ModulesPath 'Broom.App.psm1') -ErrorAction Stop

$LocalAppData = [Environment]::GetFolderPath('LocalApplicationData')
$Context = New-BroomContext `
    -LogPath $LogPath `
    -ConfigPath (Join-Path (Join-Path $LocalAppData 'Broom') 'broom.config.json') `
    -TemplateConfigPath (Join-Path $PSScriptRoot 'broom.config.json') `
    -UsersRoot 'C:\Users'

$ExitCode = Invoke-BroomApplication `
    -Context $Context `
    -Mode ([int]$Mode) `
    -About:$About `
    -Configure:$Configure `
    -Rescan:$Rescan `
    -ValidateConfig:$ValidateConfig `
    -WhatIf:$WhatIfPreference

exit $ExitCode
