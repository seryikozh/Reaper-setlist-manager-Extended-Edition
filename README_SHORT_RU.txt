SETLIST MANAGER v2.8 — БЫСТРАЯ УСТАНОВКА

1. Установите ReaImGui через Extensions → ReaPack → Browse packages.
2. Распакуйте архив. В REAPER откройте Actions → Show action list → ReaScript: Load...
   Выберите Setlist_Manager_Regions_v2.8.lua и запустите.
3. При первом запуске проекта выберите папку Setlists в окне Project Setup.
   По умолчанию: REAPER Resource Path/Setlist Manager/Setlists. Для постоянного
   Project ID сохраните RPP хотя бы один раз. После обновления старого проекта
   при необходимости один раз выберите прежний сет-лист в поле Load.
4. Создайте регионы REAPER. В EDIT список обновляется автоматически;
   Force Refresh запускает ручное обновление. Добавьте регионы/разделители и нажмите Save.
5. В SHOW по умолчанию открывается окно. F или кнопка Fullscreen включает полный экран.
6. Кнопка SIZE предлагает SMALL / MEDIUM / BIG. Ручной размер окна и UI Scale
   сохраняются между запусками.
7. Auto Recovery сохраняет отдельную временную копию для каждого проекта.

КЛАВИШИ SHOW
↑ / ← — предыдущая песня; ↓ / → — следующая; Space — Play/Pause/Resume;
P/N — Prev/Next; F — Window/Fullscreen.

js_ReaScriptAPI НЕ входит в архив и требуется только для локальных стрелок/Space.
Проверка: Help → Diagnostics → Keyboard API. Если Missing:
Extensions → ReaPack → Browse packages → найти js_ReaScriptAPI → Install → Apply,
затем перезапустить REAPER. Мышь и WEB-пульт работают и без него.

WEB-ПУЛЬТ
Скопируйте WEB/SetlistShow.html в REAPER Resource Path/reaper_www_root.
В Preferences → Control/OSC/web включите Web browser interface и выберите
SetlistShow.html. Setlist Manager автоматически считывает порт из настроек
REAPER; отдельное поле WEB Port в менеджере не используется.
Нажмите WEB в верхней панели: сервер проверяется, URL копируется и открывается.
Если настроено несколько HTTP-серверов, выберите нужный порт.

Не запускайте два экземпляра менеджера одновременно. Перед концертом проверьте
все функции на копии проекта. Полная инструкция: README_RU.md.
История изменений: CHANGELOG.md.
