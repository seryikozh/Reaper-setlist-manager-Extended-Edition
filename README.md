# Setlist Manager (Regions) — Extended Edition (v2.8.6)

An extended region-based setlist manager for **REAPER** built on the open-source **JuXReal** project (`reaper-live-show-controller`, **MIT** license) and `Setlist_Manager_Regions_ImGui_Styled`.

## Features
- **EDIT & SHOW Modes:** Build and organize setlists in `EDIT` mode, then switch to a focused live performance view in `SHOW` mode.
- **Bilingual UI (`EN` / `RU`):** Switch between English and Russian interface localization on the fly.
- **Sections (`SECTION`):** Insert section dividers with custom titles, subtitles, colors, and `HH:MM:SS` durations.
- **Estimated Set End (`ETA`):** Live calculation of remaining set duration and estimated finish time (with loop-aware handling).
- **Project Library:** Browse and trigger project regions outside the current setlist directly in `SHOW` mode.
- **Project Binding & Recovery:** Per-project or global setlist folders, automatic snapshots, and crash/session recovery (`Recovery`).
- **Companion & Remote:** Web companion view (`SetlistShow.html`), `ExtState` status/remote hooks, and keyboard shortcuts.

## Where Setlists Are Stored (`*.reaplaylist.txt`)
- **Default folder:** `<REAPER Resource Path>/Setlist Manager/Setlists/`
- **Custom / Per-project folder:** Configure in **Settings -> Setlist folder** (optionally enable *Use this folder for all projects*), or pick one during initial project setup.
- To load external/existing `*.reaplaylist.txt` files, place them in that active setlist folder, then click **File -> Refresh setlists** (or open **Load** in `EDIT` mode).

## Repository / Archive Contents
- `Setlist_Manager_Regions_v2.8.6.lua` — main REAPER ReaScript.
- `SetlistShow.html` — web companion / monitor interface (supports loading JSON status snapshots).
- `QUICK_INSTALL.txt` — quick installation and setup guide.
- `README.md` — project overview, features, setlist folder usage, and licensing details.

## Quick Start
1. Install **ReaImGui** via ReaPack and restart REAPER (install **js_ReaScriptAPI** as well if you need keyboard/arrow navigation in `SHOW` mode).
2. Add `Setlist_Manager_Regions_v2.8.6.lua` via **Actions -> Show action list... -> New action... -> Load ReaScript...**.
3. Put `*.reaplaylist.txt` files in `<REAPER Resource Path>/Setlist Manager/Setlists/` (or your chosen folder), create regions on your timeline, edit/save in `EDIT` mode, and switch to `SHOW` mode.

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
- **Веб-компаньон и управление:** страница `SetlistShow.html`, обмен статусом и командами через `ExtState`, горячие клавиши и пресеты масштаба интерфейса.

## Куда класть сет-листы (`*.reaplaylist.txt`)
- **Папка по умолчанию:** `<папка ресурсов REAPER>/Setlist Manager/Setlists/`
- **Своя папка / папка проекта:** настраивается через **Settings -> Setlist folder** (можно включить *Use this folder for all projects* или выбрать папку при первичной настройке проекта).
- Готовые файлы `*.reaplaylist.txt` нужно положить в выбранную папку сет-листов, после чего нажать **File -> Refresh setlists** (или открыть список **Load** во вкладке `EDIT`).

## Состав архива / репозитория
- `Setlist_Manager_Regions_v2.8.6.lua` — основной скрипт для REAPER.
- `SetlistShow.html` — веб-интерфейс / компаньон (поддерживает загрузку JSON-снимка статуса).
- `QUICK_INSTALL.txt` — краткая инструкция по установке и запуску.
- `README.md` — описание проекта, возможностей, работы с папкой сет-листов и лицензии.

## Быстрый старт
1. Установите **ReaImGui** через ReaPack и перезапустите REAPER (для управления стрелками и клавишами в режиме `SHOW` дополнительно установите **js_ReaScriptAPI**).
2. Подключите `Setlist_Manager_Regions_v2.8.6.lua` через **Actions -> Show action list... -> New action... -> Load ReaScript...**.
3. Положите файлы `*.reaplaylist.txt` в `<папка ресурсов REAPER>/Setlist Manager/Setlists/` (или в выбранную папку), разметьте регионы на таймлайне, сохраните сет-лист в `EDIT` и переключитесь в `SHOW`.

## Авторство и лицензия
- **Оригинальный автор:** JuXReal (`https://github.com/JuXReal`) — лицензия **MIT License**.
- **Расширения и сборка v2.8.6:** Kozhenevskii Sergey (2026).
- **Поддержать разработку:** https://pay.cloudtips.ru/p/797e105d (также доступно в меню `File -> Donate`).

> **Дисклеймер:** Скрипт распространяется «как есть» (AS IS), без каких-либо гарантий. Обязательно тестируйте сетап на репетиции перед живым выступлением.
