# Setlist Manager (Regions) — Extended Edition (v2.8.6)

**Setlist Manager (Regions)** is a live show setlist controller for **REAPER** based on project regions. Built on top of the open-source **JuXReal** project (`reaper-live-show-controller`, **MIT** license) and `Setlist_Manager_Regions_ImGui_Styled`, it includes the `EDIT` setlist builder, `SHOW` performance mode, `Project Library` for off-setlist region playback, bilingual `EN` / `RU` UI, and a responsive `WEB` remote.

## 1. Archive Contents
- `Setlist_Manager_Regions_v2.8.6.lua` — main REAPER ReaScript.
- `SetlistShow.html` — responsive WEB remote / companion interface for desktop, tablet, and phone (also supports loading JSON status snapshots).
- `README.md` — full installation, configuration, and usage guide (`EN` / `RU`).

> `js_ReaScriptAPI` is not bundled in the archive. It is an optional extension for capturing arrow keys and `Space` locally in `SHOW` mode (see verification and installation instructions below).

## 2. Requirements & Dependencies
- **REAPER with ReaImGui** — required.
- **REAPER built-in Web browser interface** — required only for the WEB remote.
- **js_ReaScriptAPI** — optional; required for reliable arrow-key and `Space` capture in local `SHOW` mode.

### Installing ReaImGui
1. In REAPER, open `Extensions → ReaPack → Browse packages`.
2. Search for `ReaImGui: ReaScript binding for Dear ImGui`.
3. Install the package, click **Apply**, and restart REAPER.

### Checking & Installing js_ReaScriptAPI
1. Launch **Setlist Manager** and open `Help → Diagnostics`.
2. Check the `Keyboard API` line (`Available` = loaded; `Missing` = not detected by REAPER).
3. If needed, open `Extensions → ReaPack → Browse packages`, install `js_ReaScriptAPI`, click **Apply**, and restart REAPER.

Without `js_ReaScriptAPI`, mouse, touch input, and the WEB remote continue working normally; local arrow keys and `Space` in `SHOW` mode stay disabled so keystrokes do not move focus across UI buttons.

## 3. Script Installation
1. Extract the archive and place `Setlist_Manager_Regions_v2.8.6.lua` into your REAPER scripts directory (e.g., `Scripts/Setlist Manager/`).
2. In REAPER, open `Actions → Show action list...` (`?`).
3. Click `New action... → Load ReaScript...` and select `Setlist_Manager_Regions_v2.8.6.lua`.
4. Run the action (and optionally assign a keyboard shortcut or toolbar button).
5. Do not run two instances of the manager simultaneously, as they share the same `Remote` command channel.

> Always test your setup on a backup copy of your project before going on stage.

## 4. First Launch & File Storage
When launched in a project that does not yet have an assigned setlist folder, the **Project Setup** dialog opens:
- **Default folder:** `<REAPER Path Resource>/Setlist Manager/Setlists`
- Click **Browse** to choose a custom folder.
- Enable **Use this folder for all projects** to share one global folder across all projects; leave unchecked to store the path per project.
- Click **Continue** to confirm.

To load external/existing `*.reaplaylist.txt` files, place them into the active setlist folder, then click **File → Refresh setlists** (or select them from the **Load** dropdown in `EDIT` mode).

### File Locations
- `<REAPER Path Resource>/Setlist Manager/Setlists/` — default setlists folder (`*.reaplaylist.txt`).
- `<REAPER Path Resource>/Setlist Manager/Recovery/` — temporary per-project recovery files.
- `<REAPER Path Resource>/setlist_config.json` — global manager settings.
- `<REAPER Path Resource>/reaper_www_root/SetlistShow.html` — WEB remote page.

> **Project ID & Save As:** Save your `.rpp` project at least once so its persistent project ID is written to the project file. Recovery tracks both project ID and file path fingerprint: saving a copy via *Save As* creates a separate recovery file without overwriting the original project's state.

## 5. Window Size & Interface Scaling
The **SIZE** button is located in the bottom-right corner of the window:

| Preset | Window Size | Initial UI Scale |
|---|---:|---:|
| `SMALL` | 850 × 560 | 0.90 |
| `MEDIUM` | 1024 × 680 | 1.00 |
| `BIG` | 1280 × 820 | 1.20 |

After picking a preset, you can resize the window manually or adjust independent `EDIT UI scale` / `SHOW UI scale` values in **Settings** (switching the preset state to `CUSTOM`). Switching from `EDIT` to `SHOW` opens in windowed mode; toggle fullscreen with the **Fullscreen** button or the `F` key.

## 6. Working in EDIT Mode
1. Create song regions on your REAPER timeline.
2. In `EDIT` mode, the region list updates automatically when the project changes (~0.75s interval), or manually via **Force Refresh**.
3. Select single or multiple regions (`Click` = single, `Cmd/Ctrl + Click` = toggle, `Shift + Click` = range) and click **Add** or **Add Selected** (`Continue` is off by default).
4. Use **Bulk Color** to recolor all selected regions at once.
5. Click **+ SECTION** to insert section dividers with a custom title, subtitle, color, and optional duration (`HH:MM:SS` or `MM:SS`), which is factored into total set duration and `ETA`.
6. Click **Save** to write a named `*.reaplaylist.txt` file.

## 7. Auto Recovery
The manager automatically saves a temporary per-project snapshot ~1.5 seconds after editing pauses and on script exit:
- On next launch, if differences are found against the saved setlist, you are prompted to **Restore** or **Discard**.
- Performing a regular **Save** clears the temporary recovery snapshot.

## 8. Working in SHOW Mode
- **Active Song & Clocks:** The active song is highlighted; **Region Clock** shows elapsed region time, and **Estimated Set End (`ETA`)** displays projected local finish time (`HH:MM`), accounting for active loops.
- **Project Library:** Lists project regions not included in the current setlist. Clicking **Play** in `Project Library` plays the region once without adding it to the setlist, stops at the region end, and temporarily hides `ETA`.
- **Sections:** Section dividers are skipped during transport navigation, while their configured durations remain included in total set timing.

### SHOW Keyboard Shortcuts

| Key | Action |
|---|---|
| `↑` / `←` | Previous song |
| `↓` / `→` | Next song |
| `Space` | Play / Pause / Resume |
| `P` / `N` | Previous / Next song |
| `F` | Toggle Window / Fullscreen |

*(Arrow keys and `Space` require `js_ReaScriptAPI`. Shortcuts are active when the manager window is focused and no text field is being edited.)*

## 9. WEB Remote Setup (`SetlistShow.html`)
1. In REAPER, open `Options → Show REAPER resource path in Explorer/Finder`.
2. Open or create the `reaper_www_root` folder and copy `SetlistShow.html` inside (`<REAPER Path Resource>/reaper_www_root/SetlistShow.html`).
3. Open `Preferences → Control/OSC/web` and add a **Web browser interface**.
4. Select `SetlistShow.html` as the default page and set the port to match `WEB Port` in the manager's **Settings** (default: `8080`).
5. Click the `WEB <IP>:<port>` button in the manager's top bar to copy the URL and open it in your browser. On a phone or tablet on the same Wi-Fi/LAN, open that URL using your computer's local IP address instead of `localhost`.

> The web interface relies on `main.js` served by REAPER's built-in Web Browser Interface—opening `SetlistShow.html` directly as a local file will not connect to REAPER. Use a password on your Web Interface and keep it on a trusted local network.

## 10. Troubleshooting
- **ReaImGui missing:** Install `ReaImGui` via ReaPack and restart REAPER.
- **Keyboard API: Missing:** Install `js_ReaScriptAPI` via ReaPack and restart REAPER (mouse and WEB remote still work without it).
- **WEB remote won't connect:** Verify that `Web browser interface` is enabled in REAPER, ports match, `SetlistShow.html` is inside `reaper_www_root`, and both devices are on the same local network.
- **Regions didn't update immediately:** Click **Force Refresh** in `EDIT` mode.

## 11. Credits & License
- **Original Author:** JuXReal (`https://github.com/JuXReal`) — **MIT License**.
- **Extensions & v2.8.6 Build:** Kozhenevskii Sergey (2026).
- **Support / Donate:** https://pay.cloudtips.ru/p/797e105d (also available via `File → Donate`).

Provided "AS IS", without warranty of any kind.

---

# Setlist Manager (Regions) — Extended Edition (v2.8.6)

**Setlist Manager (Regions)** — расширенный менеджер концертного сет-листа для **REAPER** на основе регионов проекта. Сборка основана на открытом проекте **JuXReal** (`reaper-live-show-controller`, лицензия **MIT**) и наработках `Setlist_Manager_Regions_ImGui_Styled`. В комплект входят редактор `EDIT`, режим выступления `SHOW`, `Project Library` для внепланового запуска регионов, двуязычный интерфейс `EN` / `RU` и адаптивный `WEB`-пульт.

## 1. Состав комплекта
- `Setlist_Manager_Regions_v2.8.6.lua` — основной скрипт для REAPER.
- `SetlistShow.html` — адаптивный WEB-пульт / компаньон для компьютера, планшета и телефона (также поддерживает загрузку JSON-снимка статуса).
- `README.md` — полная инструкция по установке, настройке и использованию (`EN` / `RU`).

> Установщик `js_ReaScriptAPI` в архив не включён. Это необязательное расширение для локального управления стрелками и `Space` в режиме `SHOW` (инструкция по проверке и установке приведена ниже).

## 2. Требования и зависимости
- **REAPER с установленным ReaImGui** — обязательно.
- **Встроенный Web browser interface REAPER** — только для работы WEB-пульта.
- **js_ReaScriptAPI** — необязательно; требуется для надёжного перехвата стрелок и `Space` в локальном режиме `SHOW`.

### Установка ReaImGui
1. В REAPER откройте `Extensions → ReaPack → Browse packages`.
2. Найдите `ReaImGui: ReaScript binding for Dear ImGui`.
3. Установите пакет, нажмите **Apply** и перезапустите REAPER.

### Проверка и установка js_ReaScriptAPI
1. Запустите **Setlist Manager** и откройте `Help → Diagnostics`.
2. Проверьте строку `Keyboard API` (`Available` — расширение загружено; `Missing` — REAPER его не видит).
3. При необходимости откройте `Extensions → ReaPack → Browse packages`, установите `js_ReaScriptAPI`, нажмите **Apply** и перезапустите REAPER.

Без `js_ReaScriptAPI` мышь, сенсорное управление и WEB-пульт продолжают работать. Локальные стрелки и `Space` в `SHOW` не включаются, чтобы клавиши не перемещали фокус по кнопкам интерфейса.

## 3. Установка скрипта
1. Распакуйте архив и поместите `Setlist_Manager_Regions_v2.8.6.lua` в папку скриптов REAPER (например, `Scripts/Setlist Manager/`).
2. В REAPER откройте `Actions → Show action list...` (`?`).
3. Нажмите `New action... → Load ReaScript...` и выберите `Setlist_Manager_Regions_v2.8.6.lua`.
4. Запустите скрипт (при необходимости назначьте горячую клавишу или кнопку на тулбаре).
5. Не запускайте одновременно два экземпляра менеджера: они используют общий канал команд `Remote`.

> Перед первым использованием на концерте обязательно проведите прогон на копии рабочего проекта.

## 4. Первый запуск и хранение файлов
При первом запуске в проекте, для которого ещё не выбрана папка сет-листов, откроется окно **Project Setup**:
- **Папка по умолчанию:** `<папка ресурсов REAPER>/Setlist Manager/Setlists`
- Нажмите **Browse**, чтобы выбрать другую папку.
- Включите **Use this folder for all projects**, если нужна одна общая папка для всех проектов; если флажок снят, путь запоминается отдельно для каждого проекта.
- Подтвердите выбор кнопкой **Continue**.

Чтобы загрузить готовые файлы `*.reaplaylist.txt`, положите их в активную папку сет-листов и нажмите **File → Refresh setlists** (либо выберите нужный файл в списке **Load** во вкладке `EDIT`).

### Где хранятся файлы
- `<папка ресурсов REAPER>/Setlist Manager/Setlists/` — сет-листы по умолчанию (`*.reaplaylist.txt`).
- `<папка ресурсов REAPER>/Setlist Manager/Recovery/` — временные файлы восстановления (отдельно для каждого проекта).
- `<папка ресурсов REAPER>/setlist_config.json` — глобальные настройки менеджера.
- `<папка ресурсов REAPER>/reaper_www_root/SetlistShow.html` — страница WEB-пульта.

> **ID проекта и Save As:** Сохраните `.rpp`-проект хотя бы один раз до подготовки сет-листа, чтобы постоянный ID проекта записался в файл. Recovery учитывает ID проекта и отпечаток пути: при сохранении копии через *Save As* создаётся отдельный recovery-файл без перезаписи состояния исходного проекта.

## 5. Размер окна и масштаб интерфейса
Кнопка **SIZE** находится в правом нижнем углу окна:

| Preset | Размер окна | Начальный UI Scale |
|---|---:|---:|
| `SMALL` | 850 × 560 | 0.90 |
| `MEDIUM` | 1024 × 680 | 1.00 |
| `BIG` | 1280 × 820 | 1.20 |

После выбора пресета можно вручную менять размер окна или задать независимые значения `EDIT UI scale` / `SHOW UI scale` в **Settings** (при этом пресет переключится в `CUSTOM`). При переходе из `EDIT` в `SHOW` окно открывается в оконном режиме; полноэкранный режим включается кнопкой **Fullscreen** или клавишей `F`.

## 6. Работа в EDIT
1. Создайте регионы для песен на таймлайне проекта REAPER.
2. В `EDIT` список регионов обновляется автоматически при изменении проекта (проверка примерно раз в 0,75 с), либо вручную через **Force Refresh**.
3. Выбирайте один или несколько регионов (`Click` — один; `Cmd/Ctrl + Click` — добавить/убрать; `Shift + Click` — диапазон) и нажимайте **Add** или **Add Selected** (флаг `Continue` при добавлении выключен по умолчанию).
4. **Bulk Color** меняет цвет всех выделенных регионов разом.
5. **+ SECTION** добавляет разделитель с названием, подзаголовком, цветом и необязательной длительностью (`HH:MM:SS` или `MM:SS`), которая учитывается в общем времени сета и расчёте `ETA`.
6. Нажмите **Save**, чтобы сохранить именованный файл `*.reaplaylist.txt`.

## 7. Auto Recovery
Менеджер автоматически сохраняет временную копию сет-листа для каждого проекта примерно через 1,5 секунды после паузы в редактировании и при закрытии скрипта:
- При следующем запуске, если найдены отличия от сохранённого сет-листа, скрипт предложит **Restore** или **Discard**.
- После обычного сохранения через **Save** временная recovery-копия удаляется.

## 8. Работа в SHOW
- **Активная песня и таймеры:** текущая песня выделяется акцентом; **Region Clock** показывает прошедшее время от начала региона, а **Estimated Set End (`ETA`)** — расчётное локальное время окончания сета (`HH:MM`) с учётом активных повторов (`Loop`).
- **Project Library:** содержит регионы текущего проекта, не добавленные в выбранный сет-лист. Кнопка **Play** в `Project Library` запускает регион разово без добавления в сет-лист, останавливает воспроизведение в конце региона и временно скрывает прогноз `ETA`.
- **Разделители:** не запускаются как регионы и пропускаются при навигации транспортом, но их заданная длительность учитывается в общем времени сета.

### Клавиши в SHOW

| Клавиша | Действие |
|---|---|
| `↑` / `←` | Предыдущая песня |
| `↓` / `→` | Следующая песня |
| `Space` | Play / Pause / Resume |
| `P` / `N` | Предыдущая / следующая песня |
| `F` | Переключение Window / Fullscreen |

*(Для работы стрелок и `Space` требуется `js_ReaScriptAPI`. Клавиши срабатывают, когда окно менеджера активно и фокус не находится в поле ввода текста.)*

## 9. Настройка WEB-пульта (`SetlistShow.html`)
1. В REAPER выберите `Options → Show REAPER resource path in Explorer/Finder`.
2. Откройте или создайте папку `reaper_www_root` и скопируйте туда `SetlistShow.html` (`<папка ресурсов REAPER>/reaper_www_root/SetlistShow.html`).
3. Откройте `Preferences → Control/OSC/web` и добавьте **Web browser interface**.
4. Выберите `SetlistShow.html` в качестве страницы интерфейса и задайте порт, совпадающий с `WEB Port` в **Settings** менеджера (по умолчанию `8080`).
5. Нажмите кнопку `WEB <IP>:<port>` в верхней панели менеджера — ссылка скопируется в буфер обмена и откроется в браузере. На телефоне или планшете в той же Wi-Fi/локальной сети откройте этот адрес, используя локальный IP компьютера с REAPER вместо `localhost`.

> Веб-страница использует `main.js`, который отдаёт встроенный REAPER Web Browser Interface — открытие `SetlistShow.html` напрямую как локального файла не подключит пульт к REAPER. Используйте пароль на Web Interface и работайте только в доверенной локальной сети.

## 10. Диагностика и типовые проблемы
- **ReaImGui missing:** установите `ReaImGui` через ReaPack и перезапустите REAPER.
- **Keyboard API: Missing:** установите `js_ReaScriptAPI` через ReaPack и перезапустите REAPER (мышь и WEB-пульт остаются доступны).
- **WEB не подключается:** проверьте, что `Web browser interface` включён в REAPER, порты совпадают, `SetlistShow.html` лежит в `reaper_www_root`, а устройства находятся в одной сети.
- **Регионы не обновились сразу:** нажмите **Force Refresh** во вкладке `EDIT`.

## 11. Авторство и лицензия
- **Оригинальный автор:** JuXReal (`https://github.com/JuXReal`) — лицензия **MIT License**.
- **Расширения и сборка v2.8.6:** Kozhenevskii Sergey (2026).
- **Поддержка разработки (донат):** https://pay.cloudtips.ru/p/797e105d (доступна в меню `File → Donate`).

Скрипт распространяется бесплатно и предоставляется «как есть» (AS IS), без гарантий.