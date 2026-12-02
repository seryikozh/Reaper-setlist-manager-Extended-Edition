# Setlist Manager (Regions) — Extended Edition (v2.8.6)

An extended region-based setlist manager for **REAPER** built on the open-source **JuXReal** project (`reaper-live-show-controller`, **MIT** license) and `Setlist_Manager_Regions_ImGui_Styled`.

## Features
- **EDIT & SHOW Modes:** Build and organize setlists in `EDIT` mode, then switch to a focused live performance view in `SHOW` mode.
- **Bilingual UI (`EN` / `RU`):** Switch between English and Russian interface localization on the fly.
- **Sections (`SECTION`):** Insert section dividers with custom titles, subtitles, colors, and `HH:MM:SS` durations.
- **Estimated Set End (`ETA`):** Live calculation of remaining set duration and estimated finish time (with loop-aware handling).
- **Project Library:** Browse and trigger project regions outside the current setlist directly in `SHOW` mode.
- **Project Binding & Recovery:** Per-project or global setlist folders, automatic snapshots, and crash/session recovery (`Recovery`).
- **Companion & Remote:** Web companion view (`SetlistShow.html` in REAPER's `reaper_www_root` folder), `ExtState` status/remote hooks, and keyboard shortcuts.

## Where Setlists Are Stored (`*.reaplaylist.txt`)
- **Default folder:** `<REAPER Resource Path>/Setlist Manager/Setlists/`
- **Custom / Per-project folder:** Configure in **Settings -> Setlist folder** (optionally enable *Use this folder for all projects*), or pick one during initial project setup.
- To load external/existing `*.reaplaylist.txt` files, place them in that active setlist folder, then click **File -> Refresh setlists** (or open **Load** in `EDIT` mode).

## Repository / Archive Contents
- `Setlist_Manager_Regions_v2.8.6.lua` — main REAPER ReaScript.
- `SetlistShow.html` — web companion / monitor interface (place in REAPER's `reaper_www_root` folder; supports loading JSON status snapshots).
- `README.md` — installation steps, project overview, features, setlist folder usage, and licensing details.

## Installation & Quick Start
1. **Install dependencies in REAPER:**
   - Install **ReaImGui** via *ReaPack -> Browse -> ReaImGui*, then restart REAPER.
   - For keyboard and arrow-key control in `SHOW` mode, also install **js_ReaScriptAPI** via ReaPack.
2. **Copy & register the script and web companion:**
   - Put `Setlist_Manager_Regions_v2.8.6.lua` in your REAPER scripts folder (e.g., `Scripts/Setlist Manager/`).
   - Put `SetlistShow.html` inside `<REAPER Resource Path>/reaper_www_root/` (create the `reaper_www_root` folder inside REAPER's resource directory if it doesn't exist yet).
   - Open **Actions -> Show action list...** (key `?`), click **New action... -> Load ReaScript...**, select `Setlist_Manager_Regions_v2.8.6.lua`, and bind a shortcut or toolbar button if desired.
3. **Setlist files & first launch:**
   - Place `*.reaplaylist.txt` files in `<REAPER Resource Path>/Setlist Manager/Setlists/` (or your chosen folder), create regions on your timeline, assemble/save your setlist in `EDIT` mode, and switch to `SHOW` mode.

## Credits & License
- **Original Author & Concept:** JuXReal (`https://github.com/JuXReal`) — **MIT License**.
- **Extensions & v2.8.6 Build:** Kozhenevskii Sergey (2026).
- **Support / Donate:** https://pay.cloudtips.ru/p/797e105d (also accessible via `File -> Donate`).

> **Disclaimer:** Provided "AS IS" without warranty of any kind. Always test thoroughly in rehearsal before a live show.

---

# Setlist Manager (Regions) — Extended Edition (v2.8.6)

Расширенный менеджер сет-листов по регионам для **REAPER**, основанный на открытом проекте **JuXReal** (`reaper-live-show-controller`, лицензия **MIT**) и наработках `Setlist_Manager_Regions_ImGui_Styled`.

## Возможности
- **Режимы EDIT и SHOW:** сборка и редактирование сет-листа в `EDIT` и рабочий экран для выступлений в `SHOW`.
- **Интерфейс на двух языках (`EN` / `RU`):** быстрое переключение между английским и русским языками.
- **Разделы (`SECTION`):** добавление разделителей со своим названием, подзаголовком, цветом и длительностью в формате `HH:MM:SS`.
- **Прогноз окончания сета (`ETA`):** расчёт оставшегося времени и примерного времени завершения сета с учётом активных повторов (`Loop`).
- **Библиотека проекта:** быстрый доступ к регионам проекта, не входящим в текущий сет-лист, прямо в режиме `SHOW`.
- **Привязка к проекту и Recovery:** отдельные папки под проекты или единая глобальная папка, автосохранение слепков и восстановление после сбоя.
- **Веб-компаньон и управление:** страница `SetlistShow.html` (кладётся в `<папка ресурсов REAPER>/reaper_www_root/`), обмен статусом и командами через `ExtState`, горячие клавиши и пресеты масштаба интерфейса.

## Куда класть сет-листы (`*.reaplaylist.txt`)
- **Папка по умолчанию:** `<папка ресурсов REAPER>/Setlist Manager/Setlists/`
- **Своя папка / папка проекта:** настраивается через **Settings -> Setlist folder** (можно включить *Use this folder for all projects* или выбрать папку при первичной настройке проекта).
- Готовые файлы `*.reaplaylist.txt` нужно положить в выбранную папку сет-листов, после чего нажать **File -> Refresh setlists** (или открыть список **Load** во вкладке `EDIT`).

## Состав архива / репозитория
- `Setlist_Manager_Regions_v2.8.6.lua` — основной скрипт для REAPER.
- `SetlistShow.html` — веб-интерфейс / компаньон (нужно положить в `<папка ресурсов REAPER>/reaper_www_root/`; поддерживает загрузку JSON-снимка статуса).
- `README.md` — установка, быстрый старт, описание возможностей, работа с папкой сет-листов и лицензия.

## Установка и быстрый старт
1. **Установите зависимости в REAPER:**
   - Установите **ReaImGui** через *ReaPack -> Browse -> ReaImGui*, затем перезапустите REAPER.
   - Для управления стрелками и клавишами в режиме `SHOW` дополнительно установите **js_ReaScriptAPI** через ReaPack.
2. **Скопируйте и подключите скрипт и веб-компаньон:**
   - Поместите `Setlist_Manager_Regions_v2.8.6.lua` в папку скриптов REAPER (например, `Scripts/Setlist Manager/`).
   - Поместите `SetlistShow.html` в папку `reaper_www_root` внутри папки ресурсов REAPER (`<папка ресурсов REAPER>/reaper_www_root/`; если её ещё нет, создайте вручную).
   - Откройте **Actions -> Show action list...** (клавиша `?`), нажмите **New action... -> Load ReaScript...**, выберите `Setlist_Manager_Regions_v2.8.6.lua` и при необходимости назначьте хоткей или кнопку на тулбаре.
3. **Файлы сет-листов и первый запуск:**
   - Положите файлы `*.reaplaylist.txt` в `<папка ресурсов REAPER>/Setlist Manager/Setlists/` (или в выбранную папку), разметьте регионы на таймлайне, сохраните сет-лист в `EDIT` и переключитесь в `SHOW`.

## Авторство и лицензия
- **Оригинальный автор:** JuXReal (`https://github.com/JuXReal`) — лицензия **MIT License**.
- **Расширения и сборка v2.8.6:** Kozhenevskii Sergey (2026).
- **Поддержать разработку:** https://pay.cloudtips.ru/p/797e105d (также доступно в меню `File -> Donate`).

> **Дисклеймер:** Скрипт распространяется «как есть» (AS IS), без каких-либо гарантий. Обязательно тестируйте сетап на репетиции перед живым выступлением.
