[![license](https://img.shields.io/github/license/mashape/apistatus.svg)](https://github.com/anst-foto/Broom/blob/master/LICENSE)  
![Language: PowerShell](https://img.shields.io/badge/language-PowerShell-blue.svg)
[![CodeFactor](https://www.codefactor.io/repository/github/anst-foto/broom/badge/master)](https://www.codefactor.io/repository/github/anst-foto/broom/overview/master)

[![GitHub: Broom](https://img.shields.io/badge/GitHub-Broom-orange.svg)](https://github.com/anst-foto/Broom)  
[![PowerShell Gallery: Broom](https://img.shields.io/badge/PowerShell%20Gallery-Broom-orange.svg)](https://www.powershellgallery.com/packages/Broom)

# Broom \(Метла\)

PowerShell-скрипт по очистке кэша браузеров и Корзины, удалению временных файлов.

---

* **Очистка кэша и Корзины, удаление временных файлов \(PowerShell\)**
* **© Starinin Andrey \(AnSt\), 2017**
* **© Автономное учреждение Воронежской области 'Многофункциональный центр предоставления государственных и муниципальных услуг', 2017**
* [**MIT License**](/LICENSE)
* **Версия: 0.29.4 \(декабрь 2026\)**
* [**GitHub**](https://github.com/anst-foto/Broom) \| [**PowerShell Gallery**](https://www.powershellgallery.com/packages/Broom)
* **Основано на коде -** [**Lee Bhogal**](https://github.com/lemtek/Powershell) \| **By Lee Bhogal, Paradise Computing Ltd - June 2014**
* **Сборка в EXE** через модуль [**PS2EXE**](https://github.com/MScholtes/PS2EXE) (v1.0.18, Markus Scholtes) из PowerShell Gallery \| графика — [**Win-PS2EXE**](https://github.com/MScholtes/Win-PS2EXE)
* **Модели:** DeepSeek V4.1 Flash, GigaChat-4-Reasoning
* **Клиент:** [**MultiTool**](https://auth.multitool.works/invite/VSuwyJih-WpS-GGUMgg8HT2a)

---

## Изменения:

[CHANGELOG.md](/CHANGELOG.md)

---

## Что делает?

* Очищает кэши браузеров и другие цели, перечисленные в конфиге, у всех пользователей компьютера
* Очищает Корзину Windows \(по дискам из конфига\)
* Удаляет временные файлы пользователя и системы
* Выводит на экран информацию об удалённых файлах

Скрипт **не** удаляет папки «Загрузки», документы пользователей и журналы Windows (Defender, SRUM, `Windows\Logs`).

## Браузеры:

Список известных браузеров и путей кэша берётся только из конфига; в шаблоне `broom.config.json` по умолчанию указаны:

* Microsoft Edge \(включая Edge SxS\)
* Cent Browser
* Vivaldi
* Mozilla Firefox
* Google Chrome
* Chromium
* Яндекс.Браузер
* Opera
* Internet Explorer
* Waterfox \(кэш\)

## Установка:

Установка не требуется  
1. Скачивайте с репозитория GitHub zip-архив - [https://github.com/anst-foto/Broom/archive/master.zip](https://github.com/anst-foto/Broom/archive/master.zip) _Доступен только PS-скрипт, EXE собирается командой `.\ConvertPS2EXE.ps1`_  
2. Сохраняете скрипт из PowerShell Gallery - `Save-Script -Name Broom -Path <path>`. _Доступен только PS-скрипт; при отсутствии шаблона конфиг создаётся пустым и настраивается через `-Configure`_
3. Выбирайте релиз и скачивайте - [https://github.com/anst-foto/Broom/releases](https://github.com/anst-foto/Broom/releases) _EXE-файл публикуется как артефакт релиза_

## Конфигурация

Скрипт не содержит списка браузеров и путей очистки — всё берётся из конфига:

* Рабочий конфиг: `%LOCALAPPDATA%\Broom\broom.config.json`
* Шаблон: `broom.config.json` рядом со скриптом
* Схема: `broom.config.schema.json` рядом со скриптом \(JSON Schema draft 2020-12\)

При первом запуске рабочий конфиг копируется из шаблона и дополняется результатами сканирования установленных браузеров и Temp-папок; далее используется только рабочий конфиг. Если шаблона нет, создаётся пустой конфиг \(`knownBrowsers: {}`, `targets: []`\) и выводится сообщение с указанием запустить `-Configure`. Обновления скрипта существующий рабочий конфиг не перезаписывают; новые браузеры добавляются вручную.

Структура:

* `version` — версия формата \(`1`\);
* `scannedAt` — время последнего сканирования;
* `knownBrowsers` — описания браузеров для поиска: `installPaths` \(типичные места установки, переменные окружения раскрываются\) и `cachePaths` \(пути кэша относительно профиля пользователя, поддерживаются маски `*`\);
* `targets` — реестр целей очистки: `id`, `group` \(`browsers`, `temp`, `recyclebin`, `custom`\), `kind` \(`browser`, `folder`, `recyclebin`\), `name`, `enabled`, `custom`, а также `paths` \(для `browser`/`folder`\) или `drives` \(для `recyclebin`; пустой список — все локальные фиксированные диски\).

Режимы очистки берут цели по группе: режим 1 — `browsers`, режим 2 — `temp` и `recyclebin`, режим 3 — все.

Управление:

* `.\Broom.ps1 -Configure` — меню настройки: показать конфиг, включить/отключить цель, изменить пути, настроить диски Корзины, добавить/удалить пользовательскую папку, управлять `knownBrowsers`, пересканировать цели, проверить конфиг;
* `.\Broom.ps1 -Rescan` — пересканировать браузеры и Temp по `knownBrowsers` \(пользовательские цели и состояние `enabled` сохраняются\);
* `.\Broom.ps1 -ValidateConfig` — проверить конфиг по схеме \(код возврата `0` — корректен, `1` — ошибки\); права администратора не нужны.

## Безопасность запуска

* Скрипт **безвозвратно** удаляет файлы кэша и содержимое Корзины, работает с профилями всех пользователей.
* Перед первым запуском сделайте резервную копию и прогоните вхолостую: `.\Broom.ps1 -Mode 1 -WhatIf` — покажет, что было бы удалено.
* Массовое удаление в профилях может быть заблокировано антивирусом или EDR; такие записи попадут в журнал ошибок.
* Требуются права администратора: скрипт проверяет членство в группе «Администраторы» и без прав завершается с кодом 1. Для `-About`, `-Configure` и `-ValidateConfig` проверка прав не выполняется; `-Rescan` тоже работает без неё, но для чтения профилей других пользователей может понадобиться администратор.

## Параметры

| Параметр | Назначение |
|---|---|
| `-Mode 1` | только кэши браузеров |
| `-Mode 2` | только Корзина и временные файлы |
| `-Mode 3` | полная очистка |
| `-WhatIf` | сухой прогон без удаления |
| `-LogPath <путь>` | куда писать журнал ошибок, по умолчанию `%LOCALAPPDATA%\Broom\broom.log` |
| `-About` | сведения о программе и выход |
| `-Configure` | меню настройки конфига и выход |
| `-Rescan` | пересканировать браузеры и Temp и выход |
| `-ValidateConfig` | проверить конфиг и выйти \(0 — корректен, 1 — ошибки\) |

Без `-Mode` скрипт показывает интерактивное меню.

```powershell
. \Broom.ps1 -Mode 1 -WhatIf
. \Broom.ps1 -Mode 3 -LogPath C:\Logs\broom.log
. \Broom.ps1 -Configure
. \Broom.ps1 -Rescan
. \Broom.ps1 -ValidateConfig
```

## Журнал ошибок

Неудачные удаления \(занятый файл, нет прав, путь занят антивирусом\) не прерывают работу: каждая неудача пишется в журнал и выводится в итоговой сводке.

* По умолчанию: `%LOCALAPPDATA%\Broom\broom.log`
* Формат: `ГГГГ-ММ-ДД ЧЧ:ММ:СС  <путь>: <причина>`
* Отключить журнал: `-LogPath '`
* Код возврата: `0` — без ошибок, `2` — были неудачи, `1` — ошибка \(нет прав, не удалось получить список пользователей, конфиг отсутствует/пуст/невалиден\)

## Меню:

1. Очистить только кэши браузеров
2. Очистить только Корзину и временные файлы \(RecycleBin & Temp\)
3. Очистить кэши браузеров и Корзину с временными файлами \(RecycleBin & Temp\)
4. Проверить конфиг
5. Выход

Перед запуском закройте браузеры. Для очистки системных временных файлов и профилей других пользователей требуются права администратора.

---

## Версии:

* PowerShell-скрипт, работает в Windows PowerShell 5.1 и PowerShell 7
* Скомпилированный EXE-файл собирается модулем **PS2EXE 1.0.18** \(PowerShell 5.1-совместимые скрипты, .NET Framework 4.x\)

---

### Сборка EXE \(PS2EXE\)

Код PS2EXE больше не хранится в репозитории — используется модуль из PowerShell Gallery:

```powershell
Install-Module ps2exe -Scope CurrentUser
.\ConvertPS2EXE.ps1            # или .\ConvertPS2EXE.ps1 -InstallModule
```

Сборка создаёт `Broom.exe` с манифестом `requireAdmin` \(UAC\), иконкой и версией. Файл `Broom.exe` в репозиторий не коммитится — он попадает только в релизы.

* Модуль: [**PS2EXE**](https://github.com/MScholtes/PS2EXE) v1.0.18 by Markus Scholtes — License: **MS-PL**
* Графическая оболочка: [**Win-PS2EXE**](https://github.com/MScholtes/Win-PS2EXE) v1.0.1.3, License: MIT
* Первоначальный скрипт — Ingo Karstein

## Ветвление \(Git Flow\)

Репозиторий ведётся по модели Git Flow, но без внешних инструментов — только обычные команды git:

* `master` — только релизы, каждая версия помечается тегом `V<версия>` \(например `V0.29.4`\)
* `develop` — интеграция, сюда сливается готовая работа
* `feature/<название>` — от `develop`, сливается обратно в `develop` через `--no-ff`
* `release/<версия>` — от `develop`, перед выпуском: правки версии, затем `--no-ff` в `master` + тег + `--no-ff` в `develop`
* `hotfix/<название>` — от `master`, после исправления: `--no-ff` в `master` + тег + `--no-ff` в `develop`

```powershell
# новая функциональность
git switch -c feature/имя develop
# ... коммиты ...
git switch develop && git merge --no-ff feature/имя

# выпуск версии
git switch -c release/0.29.4 develop
git switch master && git merge --no-ff release/0.29.4 && git tag -a V0.29.4 -m "Broom 0.29.4"
git switch develop && git merge --no-ff release/0.29.4

# срочное исправление
git switch -c hotfix/имя master
git switch master && git merge --no-ff hotfix/имя && git tag -a V0.29.5 -m "Broom 0.29.5"
git switch develop && git merge --no-ff hotfix/имя
```

## Проверки \(CI\)

При пуше в `master`, `develop`, `release/**`, `hotfix/**` и при pull request в `develop`/`master` запускается GitHub Actions \(`.github/workflows/ci.yml`\):

* **PSScriptAnalyzer** — на `windows-latest` и `ubuntu-latest`, правила и исключения заданы в `PSScriptAnalyzerSettings.psd1` \(ошибки и предупреждения = падение сборки\)
* **Разбор скриптов** — все `.ps1` проверяются парсером в PowerShell 7 и Windows PowerShell 5.1
* **Проверка версии** — `Test-ScriptFileInfo` для `Broom.ps1` \(`.VERSION` должен быть валидным `System.Version`\)

Локально то же самое:

```powershell
Install-Module PSScriptAnalyzer -Scope CurrentUser
Invoke-ScriptAnalyzer -Path . -Recurse -Severity Error, Warning -Settings ./PSScriptAnalyzerSettings.psd1
```

## Последние правки (2026)

* **Модели:** DeepSeek V4.1 Flash, GigaChat-4-Reasoning
* **Клиент:** [**MultiTool**](https://auth.multitool.works/invite/VSuwyJih-WpS-GGUMgg8HT2a)
* **Коммиты:** `a56e366`, `a9e60a4`, `34e7570`, `e323e13` — удаление режимов очистки Загрузок и журналов Windows, исправление вызова Edge, версия 0.29.4 (права администратора, обработка ошибок, Clear-RecycleBin, актуальные пути кэшей), `.gitattributes` и `.editorconfig`
* Переход сборки на модуль PS2EXE 1.0.18 из PowerShell Gallery, каталог `ps2exe-gui/` удалён
