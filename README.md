# Setlist Manager (Regions) — Extended Edition (v2.8.6)

A region-based setlist manager for **REAPER** with `EDIT` / `SHOW` modes, section dividers (`SECTION`), live `ETA` calculation, off-setlist region playback (`Project Library`), bilingual `EN` / `RU` UI, and a web remote (`SetlistShow.html`).

## 1. Installation & Where to Put Files

1. **Install dependencies (via `Extensions → ReaPack → Browse packages`):**

   * **ReaImGui** *(required)* — install and restart REAPER.

   * **js_ReaScriptAPI** *(optional)* — needed only if you want arrow keys and `Space` to work locally in `SHOW` mode.

2. **Place the files:**

   * `Setlist_Manager_Regions_v2.8.6.lua` → put in your REAPER scripts folder (e.g. `Scripts/Setlist Manager/`) and load via `Actions → Show action list... (?) → New action... → Load ReaScript...`.

   * `SetlistShow.html` → put in `<REAPER Path Resource>/reaper_www_root/` (open via `Options → Show REAPER resource path in Explorer/Finder`; create `reaper_www_root` if it doesn't exist).

   * **Setlist files (`*.reaplaylist.txt`)** → default folder is `<REAPER Path Resource>/Setlist Manager/Setlists/`. You can also choose a custom or per-project folder during first launch (**Project Setup**) or in **Settings → Setlist folder**.

3. **Web remote setup (if needed):**

   * Go to `Preferences → Control/OSC/web` → **Add** → **Web browser interface**.

   * Select `SetlistShow.html` as the page and set the port to match `WEB Port` in the script's **Settings** (default `8080`).

## 2. How to Use (Quick Workflow)

* **Prepare the project:** Create regions for your songs on the REAPER timeline and save the `.rpp` project at least once (so Recovery binds properly to the project ID).

* **EDIT mode:** Select regions (`Click`, `Ctrl/Cmd + Click`, `Shift + Click`), add them to the setlist (**Add / Add Selected**), insert section breaks (**+ SECTION** with optional `HH:MM:SS` or `MM:SS` duration), and click **Save** to write a `*.reaplaylist.txt` file.

* **SHOW mode:** Click a song or use `↑` / `↓` / `←` / `→` (`P` / `N`) to switch tracks, `Space` to Play/Pause, and `F` for Fullscreen.

  * **ETA** shows estimated local finish time (`HH:MM`).

  * **Project Library** lets you trigger regions outside the current setlist once without adding them to the set.

* **Web Remote:** Click `WEB <IP>:<port>` in the top bar to open or copy the URL for your phone/tablet on the same Wi-Fi network (use your PC's local IP instead of `localhost`).

## 3. FAQ

* **I dropped existing `*.reaplaylist.txt` files into the folder, why don't I see them?**

  Click **File → Refresh setlists** (or reopen the **Load** dropdown in `EDIT`). Make sure they are in the active setlist folder set in **Settings → Setlist folder**.

* **Arrow keys and `Space` don't work in `SHOW` mode.**

  Check `Help → Diagnostics`. If `Keyboard API` says `Missing`, install `js_ReaScriptAPI` via ReaPack and restart REAPER.

* **The web page opens, but buttons don't control REAPER.**

  Don't open `SetlistShow.html` directly from disk as a local file—open it through REAPER's Web Browser Interface URL (`http://<IP>:8080`), otherwise REAPER's `main.js` won't load.

* **What happens if REAPER crashes before I hit Save?**

  Auto Recovery saves a temporary snapshot ~1.5s after edits and offers **Restore / Discard** on next launch.

* **Can I run two copies of the script at once?**

  No—they share the same `Remote` command channel and will conflict.

## 4. Credits & License

* **Original Author:** JuXReal (`https://github.com/JuXReal`) — **MIT License** (`reaper-live-show-controller`).

* **Extensions & v2.8.6 Build:** Kozhenevskii Sergey (2026) — Telegram: https://t.me/Seryi_kozh

* **Support / Donate:** https://pay.cloudtips.ru/p/797e105d

Distributed free of charge "AS IS", without warranty of any kind. Test on a backup project before a live show.

---

# Setlist Manager (Regions) — Extended Edition (v2.8.6)

Менеджер сет-листов для **REAPER** на основе регионов: режимы `EDIT` и `SHOW`, разделители сета (`SECTION`), расчёт времени окончания (`ETA`), запуск песен вне сет-листа (`Project Library`), интерфейс `EN` / `RU` и веб-пульт (`SetlistShow.html`).

## 1. Установка и куда что класть

1. **Установите зависимости (`Extensions → ReaPack → Browse packages`):**

   * **ReaImGui** *(обязательно)* — установить и перезапустить REAPER.

   * **js_ReaScriptAPI** *(по желанию)* — нужен только для управления стрелками и `Space` в режиме `SHOW`.

2. **Разложите файлы по папкам:**

   * `Setlist_Manager_Regions_v2.8.6.lua` → положите в папку скриптов REAPER (например, `Scripts/Setlist Manager/`) и подключите через `Actions → Show action list... (?) → New action... → Load ReaScript...`.

   * `SetlistShow.html` → положите в `<папка ресурсов REAPER>/reaper_www_root/` (открыть папку ресурсов: `Options → Show REAPER resource path in Explorer/Finder`; если папки `reaper_www_root` нет — создайте её).

   * **Файлы сет-листов (`*.reaplaylist.txt`)** → по умолчанию лежат в `<папка ресурсов REAPER>/Setlist Manager/Setlists/`. Свою папку (общую или под конкретный проект) можно выбрать при первом запуске (**Project Setup**) или в **Settings → Setlist folder**.

3. **Настройка веб-пульта (если нужен):**

   * Откройте `Preferences → Control/OSC/web` → **Add** → **Web browser interface**.

   * Выберите страницу `SetlistShow.html` и укажите порт такой же, как `WEB Port` в **Settings** скрипта (по умолчанию `8080`).

## 2. Как пользоваться (кратко)

* **Подготовка проекта:** разметьте песни регионами на таймлайне и хотя бы один раз сохраните `.rpp`-проект (чтобы к нему корректно привязался Auto Recovery).

* **Режим EDIT:** выделите регионы (`Click`, `Ctrl/Cmd + Click`, `Shift + Click`), закиньте в сет-лист (**Add / Add Selected**), при необходимости добавьте разделители (**+ SECTION** с длительностью `HH:MM:SS` или `MM:SS`) и нажмите **Save**, чтобы сохранить `*.reaplaylist.txt`.

* **Режим SHOW:** переключайте песни кликом или клавишами `↑` / `↓` / `←` / `→` (`P` / `N`), старт/пауза — `Space`, полный экран — `F`.

  * **ETA** показывает расчётное время окончания сета (`HH:MM`).

  * **Project Library** позволяет разово запустить регион, которого нет в сет-листе, не добавляя его в программу.

* **Веб-пульт:** нажмите `WEB <IP>:<port>` в верхней панели, чтобы открыть или скопировать ссылку для телефона/планшета в той же Wi-Fi сети (вместо `localhost` используйте локальный IP компьютера).

## 3. FAQ

* **Закинул готовые `*.reaplaylist.txt` в папку, но их нет в списке. Что делать?**

  Нажмите **File → Refresh setlists** (или откройте выпадающий список **Load** в `EDIT`) и проверьте, что файлы лежат именно в той папке, которая выбрана в **Settings → Setlist folder**.

* **В режиме `SHOW` не работают стрелки и `Space`.**

  Откройте `Help → Diagnostics`. Если в строке `Keyboard API` написано `Missing`, поставьте `js_ReaScriptAPI` через ReaPack и перезапустите REAPER.

* **Страница `SetlistShow.html` открывается, но кнопки не управляют REAPER.**

  Не открывайте HTML-файл двойным кликом с диска — его нужно открывать именно по адресу веб-интерфейса REAPER (`http://<IP>:8080`), иначе не подгрузится системный `main.js`.

* **Что будет, если REAPER вылетит до нажатия Save?**

  Auto Recovery сохраняет временный слепок через ~1,5 секунды после правок и при следующем запуске предложит **Restore / Discard**.

* **Можно запустить два окна скрипта одновременно?**

  Нет, они используют общий канал команд `Remote` и будут мешать друг другу.

## 4. Авторство и лицензия

* **Оригинальный автор:** JuXReal (`https://github.com/JuXReal`) — лицензия **MIT License** (`reaper-live-show-controller`).

* **Расширения и сборка v2.8.6:** Kozhenevskii Sergey (2026) — Telegram: https://t.me/Seryi_kozh

* **Поддержка разработки (донат):** https://pay.cloudtips.ru/p/797e105d

Скрипт распространяется бесплатно «как есть» (AS IS), без гарантий. Перед концертом обязательно прогоните сетап на копии проекта.
