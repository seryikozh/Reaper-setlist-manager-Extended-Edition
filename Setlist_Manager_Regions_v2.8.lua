-- ============================================================
--  Setlist_Manager_Regions_ImGui_Styled.lua  (SAFE MODE + REMOTE)
--  Setlist Manager for REAPER regions with a styled GUI,
--  Light/Dark, fullscreen, help, UI scale, A/B file sync
--  Version: 2.8 (Unified Lua/WEB interface, manual remote URL and independent themes)
-- ============================================================


-- ============================================================
-- SECTION 1 — REQUIREMENTS, CONFIG & GLOBAL STATE
-- ============================================================

if not reaper or not reaper.ImGui_CreateContext then
  reaper.MB("ReaImGui is not installed.\nExtensions → ReaPack → Browse → install 'ReaImGui', then restart REAPER.", "Setlist Manager", 0)
  return
end

local APP = "Setlist Manager (Regions) – Styled"
local VER = "2.8"  -- Unified Lua/WEB interface, manual remote URL and independent themes

-- Persistenz-Namespace für Settings
local EXT_NS = "SetlistMgrStyled"

local _, _script_path = reaper.get_action_context()
local SCRIPT_DIR = (_script_path and _script_path:match("^(.*)[/\\]")) or reaper.GetResourcePath()
local PATH_CONFIG = reaper.GetResourcePath() .. "/setlist_config.json"
local V271 = {
  RECOVERY_DIR = reaper.GetResourcePath() .. "/Setlist Manager/Recovery",
  GLOBAL_DIR_SET = reaper.GetResourcePath() .. "/Setlist Manager/Setlists",
  USE_GLOBAL_SETLIST_FOLDER = false,
  LEGACY_MIGRATION_PATH = nil,
  WINDOW_MODE_REV = 2,
  window_resize_pending = false,
  window_w = 1024, window_h = 680,
  size_preset = "MEDIUM",
  last_geometry_poll = 0,
  WEB_PORT = 8080, -- legacy compatibility
  WEB_URL = "",
  PROJECT_EXT_NS = "SetlistManagerProject271",
  active_project = nil, active_project_id = nil, active_project_path = "",
  last_project_state_count = -1, last_project_check = 0, PROJECT_SCAN_INTERVAL = 0.75,
  recovery_pending = false, recovery_popup_opened = false, recovery_data_pending = nil,
  last_saved_snapshot = nil, recovery_pending_snapshot = nil, recovery_pending_since = nil,
  recovery_last_check = 0, RECOVERY_DEBOUNCE = 1.5,
  first_project_setup_pending = false, first_project_setup_opened = false,
  warning_popup_open = false, regions_dirty = false,
  quick_start_path = reaper.GetResourcePath() .. "/Setlist Manager/Setlists",
  quick_start_use_global = false
}
local DIR_SET_DEFAULT = reaper.GetResourcePath() .. "/Setlist Manager/Setlists"
local DIR_SET = DIR_SET_DEFAULT
local PATH_STATUS_DEFAULT = SCRIPT_DIR .. "/status.json"
local PATH_STATUS = PATH_STATUS_DEFAULT

local WRITE_IVL = 0.50
local TIME_EPS = 0.08
local UI_SCALE_EDIT = 1.00
local UI_SCALE_SHOW = 1.00
local UI_SCALE = UI_SCALE_EDIT -- Active scale; switched automatically with EDIT/SHOW mode
local UI_LANG = "EN"
local WINDOW_DEFAULT_REV = 9
local startup_resize_pending = true
local USE_ONLY_DEFAULT_FONT = false
local SHOW_WARNING = true

-- Do not enable Dear ImGui directional keyboard navigation: in SHOW mode the
-- arrow keys are transport controls, not focus-navigation controls.
local context_flags = (reaper.ImGui_ConfigFlags_None and reaper.ImGui_ConfigFlags_None()) or 0
local ctx = reaper.ImGui_CreateContext(APP, context_flags)
local FONT_UI, FONT_BIG, FONT_HUGE
local theme = "Dark"
local mode  = "EDIT"
local fullscreen = false
local last_write = 0
local is_playing = false
local prev_mode = mode
local last_play_pos = 0

local regions = {}
local selected_region_indices = {} -- region idx -> true (EDIT multi-selection)
local region_selection_anchor = nil -- position in the sorted regions array
local setlist = { name = "My Set", entries = {} }
local files = {}
local current = 1
local selected_set_file = 1
local ad_hoc_region_idx = nil -- one-off playback from the full project region library
local suppress_stopped_end_check = false
local show_project_library = false
local project_library_filter = ""

-- Project-specific folders and recovery state are stored in V271.

-- SHOW keyboard transport: disable ImGui keyboard navigation while using
-- JS_VKeys for deliberate transport shortcuts. Text input is temporarily
-- re-enabled while an ImGui text field is active.
local HAS_JS_VKEYS = (type(reaper.JS_VKeys_GetDown) == "function")
  and (type(reaper.JS_VKeys_Intercept) == "function")
local show_text_input_active_last_frame = false
local transport_key_intercepts_active = false
local last_vkey_poll_time = (reaper.time_precise and reaper.time_precise()) or os.clock()
local TRANSPORT_VKEYS = {32, 37, 38, 39, 40, 69, 70, 72, 78, 80} -- Space, arrows, E/F/H/N/P

local show_help_quick = false
local show_help_keys  = false
local show_help_about = false
local show_help_diag  = false

local show_warning_pending = SHOW_WARNING
local show_info_footer = false
local REMOTE_KEY = "SetlistMgrRemote"

local settings_dirty = false
local settings_last_save = 0
local SETTINGS_SAVE_IVL = 0.5

-- ===== Settings input edit buffers =====
-- (Prevent input values from jumping while editing)
local INPUT = {
  status_path = "",   -- Bearbeitungspuffer für PATH_STATUS
  dir_set     = "",   -- Bearbeitungspuffer für DIR_SET
  set_name    = "",   -- Bearbeitungspuffer für Setlist-Namen im Settings-Menü
  use_global_setlist_folder = false,
  web_port = "8080", -- legacy compatibility
  web_url = "",
}
local settings_needs_apply = false  -- zeigt an, dass es ungespeicherte Änderungen gibt

-- UI language: user-created song/section names are never translated.
local UI_RU = {
  ["Edit"]="Редактирование", ["Show"]="Шоу", ["Dark"]="Тёмная", ["Light"]="Светлая",
  ["Settings"]="Настройки", ["File"]="Файл", ["Help"]="Справка", ["Language"]="Язык",
  ["Regions"]="Регионы", ["Reload"]="Обновить", ["Selected:"]="Выбрано:",
  ["Bulk color:"]="Общий цвет:", ["Add Selected"]="Добавить выбранные", ["Clear"]="Сбросить",
  ["Click to select  |  CMD-click: add/remove  |  SHIFT-click: range"]="Клик — выбрать | CMD-клик — добавить/убрать | SHIFT-клик — диапазон",
  ["Idx"]="№", ["Name"]="Название", ["Color"]="Цвет", ["Len (min)"]="Длит. (мин)", ["Add"]="Добавить",
  ["Setlist"]="Сет-лист", ["Save"]="Сохранить", ["Load"]="Загрузить", ["Delete"]="Удалить",
  ["Continue"]="Продолжать", ["Loop"]="Повтор", ["Up"]="Вверх", ["Down"]="Вниз", ["Del"]="Удалить",
  ["Total set time:"]="Длительность сета:", ["Duration (HH:MM:SS)"]="Длительность (ЧЧ:ММ:СС)",
  ["Prev"]="Назад", ["Next"]="Далее", ["Play"]="Пуск", ["Pause"]="Пауза", ["Resume"]="Продолжить", ["Stop"]="Стоп",
  ["Windowed"]="В окне", ["Fullscreen"]="Полный экран", ["Skip Loop"]="Пропустить повтор",
  ["Setlist:"]="Сет-лист:", ["Song"]="Песня", ["SECTION"]="РАЗДЕЛ",
  ["All project regions"]="Регионы вне сет-листа", ["Search regions..."]="Поиск регионов...",
  ["Play region"]="Пуск", ["Hide library"]="Скрыть библиотеку", ["Show library"]="Показать библиотеку",
  ["No matching regions"]="Подходящих регионов нет", ["No regions in project"]="В проекте нет регионов",
  ["All regions already in setlist"]="Все регионы проекта уже добавлены в сет-лист",
  ["SHOW keyboard requires js_ReaScriptAPI"]="Для управления стрелками и пробелом в SHOW установите js_ReaScriptAPI",
  ["Reload regions"]="Обновить регионы", ["Refresh setlists"]="Обновить сет-листы", ["Exit"]="Выход",
  ["Search regions..."]="Поиск регионов...", ["Play region"]="Воспроизвести регион",
  ["Hide library"]="Скрыть библиотеку", ["Show library"]="Показать библиотеку",
  ["Project Library"]="Библиотека проекта", ["All project regions"]="Все регионы проекта", ["Regions not in setlist"]="Регионы вне сет-листа",
  ["Play region"]="Пуск", ["All regions already in setlist"]="Все регионы проекта уже добавлены в сет-лист",
  ["Windowed"]="В окне", ["Fullscreen"]="Полный экран",
  ["Duration (HH:MM:SS)"]="Длительность (ЧЧ:ММ:СС)", ["Browse…##status"]="Обзор…##status",
  ["Browse…##dir"]="Обзор…##dir", ["Setlist name"]="Название сет-листа", ["HUD output file"]="Файл вывода HUD", ["Browse…##status"]="Обзор…##status",
  ["Show startup disclaimer"]="Показывать предупреждение при запуске", ["Setlist storage"]="Хранение сет-листов",
  ["Setlist folder"]="Папка сет-листов", ["Browse…##dir"]="Обзор…##dir", ["Use default"]="По умолчанию",
  ["Open in Explorer/Finder"]="Открыть в Finder/Проводнике", ["EDIT UI scale"]="Масштаб EDIT", ["SHOW UI scale"]="Масштаб SHOW",
  ["Repair missing entries by name"]="Восстановить отсутствующие записи по имени",
  ["Tip: Use a network share for A/B sync."]="Совет: для A/B-синхронизации используйте сетевую папку.",
  ["Pending changes: not applied"]="Есть неприменённые изменения", ["Settings are up to date"]="Настройки актуальны",
  ["Apply"]="Применить", ["Save Settings"]="Сохранить настройки", ["Quick Start"]="Быстрый старт",
  ["Shortcuts"]="Горячие клавиши", ["About & Support"]="О программе и поддержка", ["Diagnostics"]="Диагностика",
  ["Show disclaimer now"]="Показать предупреждение", ["ESTIMATED SET END"]="ОЖИДАЕМОЕ ОКОНЧАНИЕ СЕТА",
  ["LOOP ACTIVE · NO FIXED END TIME"]="ПОВТОР · НЕТ ФИКСИРОВАННОГО ОКОНЧАНИЯ",
  ["LIBRARY TRACK · ETA UNAVAILABLE"]="ТРЕК ИЗ БИБЛИОТЕКИ · ПРОГНОЗ НЕДОСТУПЕН",
  ["SELECTED: "]="ВЫБРАНО: ", ["Project Library"]="Библиотека проекта",
  ["NOW PLAYING"]="СЕЙЧАС ИГРАЕТ", ["SELECTED REGION"]="ВЫБРАННЫЙ РЕГИОН",
  ["Show library"]="Показать библиотеку", ["Hide library"]="Скрыть библиотеку"
  , ["Setlist"]="Сет-лист", ["SECTION"]="РАЗДЕЛ", ["Unnamed Region"]="Регион без названия", ["SELECTED: "]="ВЫБРАНО: ",
  ["1. Choose a setlist folder (Settings -> Setlist folder)\n2. Create regions in REAPER; the region list updates automatically (Force Refresh is available if needed)\n3. Add regions to the setlist and Save\n4. Switch to SHOW mode for performance operation"]="1. Выберите папку сет-листов (Настройки -> Папка сет-листов)\n2. Создайте регионы в REAPER — список обновится автоматически (при необходимости используйте Принудительное обновление)\n3. Добавьте регионы в сет-лист и сохраните его\n4. Переключитесь в режим SHOW для работы на концерте",
  ["Space: Play/Pause (skip current loop when Loop is enabled)\nN: Next song\nP: Previous song\nE: EDIT mode\nH: SHOW mode\nF: Fullscreen (SHOW mode only)"]="Пробел: Пуск/Пауза (пропуск повтора при включённом Loop)\nСтрелки ←/↑: Предыдущая песня\nСтрелки →/↓: Следующая песня\nN: Следующая песня\nP: Предыдущая песня\nE: Режим EDIT\nH: Режим SHOW\nF: Полный экран (только SHOW)",
  ["Disclaimer:\n\nThis script is provided without warranty. Use in live situations is entirely at your own risk. Test thoroughly before using it in a live show."]="Предупреждение:\n\nСкрипт предоставляется без гарантий. Использование на концерте осуществляется на ваш риск. Тщательно проверьте его до применения на живом выступлении.",
  ["Setlist Manager (Regions) Styled\nVersion "]="Setlist Manager (Регионы)\nВерсия ", ["A REAPER setlist controller for live performance."]="Менеджер сет-листов REAPER для управления живым выступлением.",
  ["Current Mode: "]="Текущий режим: ", ["\nStatus File: "]="\nФайл статуса: ", ["\nRegions Count: "]="\nКоличество регионов: ", ["\nSetlist Entries: "]="\nЭлементов сет-листа: ",
  ["Live Show Warning"]="Предупреждение о концерте", ["Quick Start"]="Быстрый старт",
  ["Shortcuts"]="Горячие клавиши", ["About & Support"]="О программе и поддержка", ["Diagnostics"]="Диагностика",
  ["Delete "]="Удалить ", ["Settings saved."]="Настройки сохранены.",
  ["Size"]="Размер", ["Small"]="Маленький", ["Medium"]="Средний", ["Big"]="Большой", ["CUSTOM"]="СВОЙ",
  ["Use this folder for all projects"]="Использовать эту папку для всех проектов",
  ["Welcome to Setlist Manager"]="Добро пожаловать в Setlist Manager",
  ["Choose where setlists should be stored for this project."]="Выберите, где хранить сет-листы этого проекта.",
  ["Use default folder"]="Использовать папку по умолчанию", ["Continue"]="Продолжить",
  ["Project Setup"]="Настройка проекта", ["Recovery available"]="Доступно восстановление",
  ["An autosaved setlist was found for this project. Restore it?"]="Для этого проекта найдена автосохранённая версия сет-листа. Восстановить её?",
  ["Restore"]="Восстановить", ["Discard"]="Удалить восстановление",
  ["WEB Browser Interface"]="WEB-интерфейс REAPER", ["WEB Port"]="WEB-порт", ["WEB URL"]="Адрес WEB",
  ["Enter the exact URL served by REAPER Web Browser Interface, e.g. http://192.168.1.10:8080/SetlistShow.html"]="Введите точный URL, который обслуживает REAPER Web Browser Interface, например http://192.168.1.10:8080/SetlistShow.html",
  ["Set a valid WEB URL in Settings → WEB Browser Interface first."]="Сначала укажите корректный WEB URL в Настройки → WEB Browser Interface.",
  ["WEB URL must start with http:// or https:// and contain no spaces."]="WEB URL должен начинаться с http:// или https:// и не содержать пробелов.",
  ["Open Browser"]="Открыть в браузере", ["Copy URL"]="Скопировать URL",
  ["Open + Copy URL"]="Открыть + скопировать ссылку", ["WEB address unavailable"]="Не удалось определить WEB-адрес",
  ["Original script by JuXReal"]="Исходный скрипт: JuXReal",
  ["Open GitHub"]="Открыть GitHub", ["Force Refresh"]="Обновить принудительно",
  ["Keyboard API: "]="Клавиатурный API: ", ["\nKeyboard API: "]="\nКлавиатурный API: ", ["Available"]="Доступен", ["Missing"]="Не установлен",
  ["Browse…##quick_folder"]="Обзор…##quick_folder"

}
local function L(text)
  if UI_LANG == "RU" then return UI_RU[text] or text end
  return text
end

-- Keep keyboard shortcuts from stealing text input focus
local function want_text_input()
  local io = reaper.ImGui_GetIO and reaper.ImGui_GetIO(ctx) or {}
  return (io and (io.WantCaptureKeyboard or io.WantTextInput)) and true or false
end

-- OS/Path Utils
local function is_windows() return reaper.GetOS():match("Win") ~= nil end
local function path_sep() return is_windows() and "\\" or "/" end
local function normalize_path(p)
  if not p or p=="" then return "" end
  -- Unify slashes based on OS
  if is_windows() then
    p = p:gsub("/", "\\")
  else
    p = p:gsub("\\", "/")
  end
  
  if p == "/" or p == "\\" then return p end
  if p:match("^%a:[/\\]$") then return p end -- "C:\" bzw. "C:/"
  -- UNC \\server\share
  if p:match("^[/\\][/\\][^/\\]+[/\\][^/\\]+[/\\]?$") then
    return (p:gsub("[/\\]+$", ""))
  end
  -- Normal: trailing Slashes entfernen
  return (p:gsub("[/\\]+$", ""))
end
local function path_join(a,b)
  if not a or a=="" then return b or "" end
  if not b or b=="" then return a end
  local sep = path_sep()
  a = a:gsub("[/\\]+$", "")
  b = b:gsub("^[/\\]+", "")
  return a .. sep .. b
end

local is_divider

-- Duration-Utils
local function region_duration_sec(r)
  if not r then return 0 end
  local d = (r.fin or 0) - (r.start or 0)
  if d < 0 then d = 0 end
  return d
end

-- Divider duration input/display uses HH:MM:SS. The value is stored in seconds.
local function format_section_duration(seconds)
  seconds = math.max(0, math.floor((tonumber(seconds) or 0) + 0.5))
  local h = math.floor(seconds / 3600)
  local m = math.floor(seconds / 60) % 60
  local sec = seconds % 60
  return string.format("%02d:%02d:%02d", h, m, sec)
end

local function parse_section_duration(value)
  value = tostring(value or ""):match("^%s*(.-)%s*$") or ""
  if value == "" then return 0 end
  local h, m, sec = value:match("^(%d+):(%d%d?):(%d%d?)$")
  if h then
    h, m, sec = tonumber(h), tonumber(m), tonumber(sec)
    if m > 59 or sec > 59 then return nil end
    return h * 3600 + m * 60 + sec
  end
  m, sec = value:match("^(%d+):(%d%d?)$")
  if m then
    m, sec = tonumber(m), tonumber(sec)
    if sec > 59 then return nil end
    return m * 60 + sec
  end
  return nil
end

local SECTION_DURATION_BUFFER = {}

local function entry_duration_sec(e)
  if not e then return 0 end
  if is_divider and is_divider(e) then
    return math.max(0, tonumber(e.duration_sec) or 0)
  end
  local r = (e.region_idx and (function() for _,rr in ipairs(regions) do if rr.idx==e.region_idx then return rr end end end)()) or nil
  r = r or ((e.name and (function()
      for _,rr in ipairs(regions) do if rr.name==e.name then return rr end end
    end)()) or nil)
  return region_duration_sec(r)
end

-- Format a region-relative duration as HH:MM:SS:FF using the project's
-- frame-rate/timecode settings. The offset is deliberately zero so every
-- region clock starts at 00:00:00:00, regardless of its timeline position.
local function format_region_clock(seconds)
  seconds = math.max(0, tonumber(seconds) or 0)

  if reaper.format_timestr_len then
    local ok, formatted = pcall(reaper.format_timestr_len, seconds, "", 0, 5)
    if ok and type(formatted) == "string" and formatted ~= "" then
      local h, m, s, f = formatted:match("^%s*(%-?%d+)%D+(%d+)%D+(%d+)%D+(%d+)")
      if h then
        return string.format("%02d:%02d:%02d:%02d",
          tonumber(h), tonumber(m), tonumber(s), tonumber(f))
      end
      return formatted
    end
  end

  -- Fallback for older/unusual REAPER builds where format_timestr_len fails.
  local fps = 30
  if reaper.TimeMap_curFrameRate then
    local ok, rate = pcall(reaper.TimeMap_curFrameRate, 0)
    if ok and tonumber(rate) and tonumber(rate) > 0 then fps = tonumber(rate) end
  end
  local nominal_fps = math.max(1, math.floor(fps + 0.5))
  local total_frames = math.floor(seconds * fps + 0.5)
  local frame = total_frames % nominal_fps
  local total_seconds = math.floor(total_frames / nominal_fps)
  local sec = total_seconds % 60
  local minutes = math.floor(total_seconds / 60) % 60
  local hours = math.floor(total_seconds / 3600)
  return string.format("%02d:%02d:%02d:%02d", hours, minutes, sec, frame)
end

local function setlist_total_minutes()
  local sum = 0
  for _, e in ipairs(setlist.entries) do
    sum = sum + entry_duration_sec(e)
  end
  return (sum / 60.0), sum
end

-- ===== Flat JSON helpers =====
local function json_escape_string(s)
  s = (s or "")
      :gsub('\\','\\\\')
      :gsub('"','\\"')
      :gsub('\r','\\r')
      :gsub('\n','\\n')
      :gsub('\t','\\t')
      :gsub(',', '\\u002C') -- <— wichtig: Kommata neutralisieren
  return s
end

local function json_unescape_string(s)
  s = (s or "")
      :gsub('\\u002C', ',')
      :gsub('\\r','\r')
      :gsub('\\n','\n')
      :gsub('\\t','\t')
      :gsub('\\"','"')
      :gsub('\\\\','\\')
  return s
end

local function json_encode_value(v)
  local tv = type(v)
  if tv == "nil" then return "null" end
  if tv == "string" then return '"' .. json_escape_string(v) .. '"' end
  if tv == "boolean" then return v and "true" or "false" end
  if tv == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "null" end
    return tostring(v)
  end
  if tv ~= "table" then return "null" end

  local count, max_index, is_array = 0, 0, true
  for k, _ in pairs(v) do
    count = count + 1
    if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then
      is_array = false
    elseif k > max_index then
      max_index = k
    end
  end
  if is_array and max_index == count then
    local parts = {}
    for i = 1, max_index do parts[#parts+1] = json_encode_value(v[i]) end
    return "[" .. table.concat(parts, ",") .. "]"
  end

  local keys = {}
  for k, _ in pairs(v) do if type(k) == "string" then keys[#keys+1] = k end end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do
    parts[#parts+1] = '"' .. json_escape_string(k) .. '":' .. json_encode_value(v[k])
  end
  return "{" .. table.concat(parts, ",") .. "}"
end

local function json_of(t)
  return json_encode_value(t)
end

-- Einfache, aber robuste Flat-JSON-Parsing-Funktion
local function json_parse_flat(s)
  local i, n = 1, #s
  local function skip_ws()
    while i<=n do
      local c=s:sub(i,i)
      if c==" " or c=="\t" or c=="\r" or c=="\n" then i=i+1 else break end
    end
  end
  local function parse_string()
    i=i+1
    local start=i
    local buf={}
    while i<=n do
      local c=s:sub(i,i)
      if c=='\\' then
        buf[#buf+1]=s:sub(start,i-1)
        local nextc = s:sub(i+1,i+1)
        if nextc=="" then break end
        buf[#buf+1] = "\\"..nextc
        i = i + 2
        start = i
      elseif c=='"' then
        buf[#buf+1]=s:sub(start,i-1)
        i=i+1
        return json_unescape_string(table.concat(buf))
      else
        i=i+1
      end
    end
    return json_unescape_string(table.concat(buf))
  end
  local function parse_value()
    skip_ws()
    local c = s:sub(i,i)
    if c=='"' then
      return parse_string()
    end
    local start=i
    while i<=n do
      c = s:sub(i,i)
      if c=="," or c=="}" then break end
      i=i+1
    end
    local tok = s:sub(start,i-1):match("^%s*(.-)%s*$")
    if tok=="true" then return true end
    if tok=="false" then return false end
    if tok=="null" or tok=="" then return nil end
    local num = tonumber(tok)
    if num ~= nil then return num end
    return tok
  end

  local t={}
  skip_ws()
  if s:sub(i,i) ~= "{" then return t end
  i=i+1
  while true do
    skip_ws()
    if s:sub(i,i)=="}" then i=i+1 break end
    if s:sub(i,i)~='"' then break end
    local key = parse_string()
    skip_ws()
    if s:sub(i,i) ~= ":" then break end
    i=i+1
    local val = parse_value()
    t[key]=val
    skip_ws()
    local c=s:sub(i,i)
    if c=="," then i=i+1; goto continue end
    if c=="}" then i=i+1; break end
    ::continue::
  end
  return t
end

-- ============================================================
-- SECTION 2 — HILFSFUNKTIONEN (I/O, UI, UTILS)
-- ============================================================

local function ensure_dir(p) reaper.RecursiveCreateDirectory(p, 0) end
local function readf(p) local f=io.open(p,"rb") if not f then return nil end local c=f:read("*a") f:close() return c end
local function writef(p,s)
  -- Für Status-Datei: Ordner anlegen, falls nötig
  local dir = p:match("^(.*)[/\\].-$")
  if dir and dir ~= "" then ensure_dir(dir) end
  local f=io.open(p,"wb") if not f then return false end f:write(s) f:close() return true
end
local function now() return reaper.time_precise() end
local function get_play_state() local st=reaper.GetPlayState(); return (st&1)==1,(st&2)==2 end
local function display_size()
  if reaper.ImGui_GetDisplaySize then local w,h=reaper.ImGui_GetDisplaySize(ctx) return w,h end
  if reaper.ImGui_GetIO then local io=reaper.ImGui_GetIO(ctx) return io.DisplaySize_x, io.DisplaySize_y end
  return 1280,720
end

-- Return the usable viewport area (excluding the macOS menu bar / host menu area).
-- Unlike fixed screen dimensions, this follows the active display resolution.
local function display_work_area()
  if reaper.ImGui_GetMainViewport
    and reaper.ImGui_Viewport_GetWorkPos
    and reaper.ImGui_Viewport_GetWorkSize then
    local ok_vp, viewport = pcall(reaper.ImGui_GetMainViewport, ctx)
    if ok_vp and viewport then
      local ok_pos, x, y = pcall(reaper.ImGui_Viewport_GetWorkPos, viewport)
      local ok_size, w, h = pcall(reaper.ImGui_Viewport_GetWorkSize, viewport)
      if ok_pos and ok_size and x and y and w and h and w > 0 and h > 0 then
        return x, y, w, h
      end
    end
  end
  local w, h = display_size()
  return 0, 0, w, h
end
local function SliderNumber(label, value, minv, maxv)
  if reaper.ImGui_SliderDouble then
    return reaper.ImGui_SliderDouble(ctx, label, value, minv, maxv, "%.2f")
  else
    return reaper.ImGui_SliderFloat(ctx, label, value, minv, maxv, "%.2f")
  end
end

-- Duration-Utils
local function region_duration_sec(r)
  if not r then return 0 end
  local d = (r.fin or 0) - (r.start or 0)
  if d < 0 then d = 0 end
  return d
end

local function entry_duration_sec(e)
  if not e then return 0 end
  if is_divider(e) then return math.max(0, tonumber(e.duration_sec) or 0) end
  local r = (e.region_idx and (function() for _,rr in ipairs(regions) do if rr.idx==e.region_idx then return rr end end end)()) or nil
  r = r or ((e.name and (function()
      for _,rr in ipairs(regions) do if rr.name==e.name then return rr end end
    end)()) or nil)
  return region_duration_sec(r)
end

local function setlist_total_minutes()
  local sum = 0
  for _, e in ipairs(setlist.entries) do
    sum = sum + entry_duration_sec(e)
  end
  return (sum / 60.0), sum
end


-- ===== Settings persistence (global preferences) =====
local function mark_settings_dirty() settings_dirty = true end

local function save_settings(force)
  local t = {
    theme = theme,
    ui_lang = UI_LANG,
    ui_scale = UI_SCALE,
    ui_scale_edit = UI_SCALE_EDIT,
    ui_scale_show = UI_SCALE_SHOW,
    dir_set = DIR_SET, -- legacy compatibility only; active folder is project-aware
    global_dir_set = V271.GLOBAL_DIR_SET,
    use_global_setlist_folder = V271.USE_GLOBAL_SETLIST_FOLDER,
    path_status = PATH_STATUS,
    show_warning = SHOW_WARNING,
    use_only_default_font = false,
    fullscreen = fullscreen,
    window_default_rev = WINDOW_DEFAULT_REV,
    window_mode_rev = V271.WINDOW_MODE_REV,
    window_w = V271.window_w,
    window_h = V271.window_h,
    size_preset = V271.size_preset,
    web_port = V271.WEB_PORT, -- legacy compatibility
    web_url = V271.WEB_URL,
    ver = VER
  }
  local now_t = now()
  if not force and (now_t - settings_last_save) < SETTINGS_SAVE_IVL and not settings_dirty then
    return
  end
  writef(PATH_CONFIG, json_of(t))
  settings_last_save = now_t
  settings_dirty = false
end

local function load_settings()
  local raw = readf(PATH_CONFIG)
  if raw and raw ~= "" then
    local t = json_parse_flat(raw)
    if t and next(t) ~= nil then
      theme = (t.theme == "Light") and "Light" or "Dark"
      UI_LANG = (t.ui_lang == "RU") and "RU" or "EN"
      local legacy_scale = tonumber(t.ui_scale or UI_SCALE_EDIT) or UI_SCALE_EDIT
      UI_SCALE_EDIT = tonumber(t.ui_scale_edit or legacy_scale) or legacy_scale
      UI_SCALE_SHOW = tonumber(t.ui_scale_show or legacy_scale) or legacy_scale
      UI_SCALE_EDIT = math.max(0.8, math.min(3.0, UI_SCALE_EDIT))
      UI_SCALE_SHOW = math.max(0.8, math.min(3.0, UI_SCALE_SHOW))
      UI_SCALE = UI_SCALE_EDIT

      local old_dir = normalize_path(t.dir_set or DIR_SET_DEFAULT)
      if t.use_global_setlist_folder ~= nil then
        V271.USE_GLOBAL_SETLIST_FOLDER = (t.use_global_setlist_folder == true)
        V271.GLOBAL_DIR_SET = normalize_path(t.global_dir_set or old_dir or DIR_SET_DEFAULT)
      else
        -- v2.7 used one shared folder for all projects. Preserve that behavior
        -- on upgrade; new installations get the per-project Quick Start flow.
        V271.LEGACY_MIGRATION_PATH = nil
        V271.GLOBAL_DIR_SET = old_dir
        V271.USE_GLOBAL_SETLIST_FOLDER = true
      end
      DIR_SET = old_dir
      PATH_STATUS = t.path_status or PATH_STATUS
      SHOW_WARNING = (t.show_warning ~= false)
      USE_ONLY_DEFAULT_FONT = false

      local has_saved_window_size = tonumber(t.window_w) ~= nil and tonumber(t.window_h) ~= nil
      if has_saved_window_size then
        V271.window_w = math.max(650, tonumber(t.window_w) or 1024)
        V271.window_h = math.max(420, tonumber(t.window_h) or 680)
        V271.size_preset = tostring(t.size_preset or "CUSTOM")
      else
        -- First 2.7.1 launch migrates to the MEDIUM preset once.
        V271.window_w, V271.window_h, V271.size_preset = 1024, 680, "MEDIUM"
        UI_SCALE_EDIT, UI_SCALE_SHOW, UI_SCALE = 1.00, 1.00, 1.00
      end
      V271.WEB_PORT = math.max(1, math.min(65535, math.floor(tonumber(t.web_port) or 8080)))
      V271.WEB_URL = tostring(t.web_url or "")
      startup_resize_pending = (tonumber(t.window_default_rev) or 0) < WINDOW_DEFAULT_REV or not has_saved_window_size
      V271.window_resize_pending = startup_resize_pending
      -- Every launch starts windowed; fullscreen is an explicit SHOW action.
      fullscreen = false
    end
  else
    DIR_SET = DIR_SET_DEFAULT
    V271.GLOBAL_DIR_SET = DIR_SET_DEFAULT
    V271.USE_GLOBAL_SETLIST_FOLDER = false
    V271.window_w, V271.window_h, V271.size_preset = 1024, 680, "MEDIUM"
    UI_SCALE_EDIT, UI_SCALE_SHOW, UI_SCALE = 1.00, 1.00, 1.00
    V271.WEB_PORT = 8080
    V271.WEB_URL = ""
    fullscreen = false
    startup_resize_pending = true
    V271.window_resize_pending = true
  end

  settings_dirty = true
  save_settings(true)
  INPUT.status_path = PATH_STATUS or ""
  INPUT.dir_set = DIR_SET or DIR_SET_DEFAULT
  INPUT.set_name = setlist.name or "My Set"
  INPUT.use_global_setlist_folder = V271.USE_GLOBAL_SETLIST_FOLDER
  INPUT.web_port = tostring(V271.WEB_PORT)
  INPUT.web_url = V271.WEB_URL or ""
  settings_needs_apply = false
end

local function save_prefs() mark_settings_dirty() end
local function has_js_api() return reaper.JS_Dialog_BrowseForSaveFile ~= nil end

local function browse_for_status_path()
  local initial = (INPUT.status_path ~= "" and INPUT.status_path) or PATH_STATUS or (SCRIPT_DIR .. "/status.json")
  local dir = initial:match("^(.*)[/\\].-$") or SCRIPT_DIR
  local fn  = initial:match("^.*[/\\](.-)$") or "status.json"
  if has_js_api() then
    local ok, out = reaper.JS_Dialog_BrowseForSaveFile("Choose status.json", dir, fn, "JSON (*.json)\0*.json\0All files (*.*)\0*.*\0")
    if ok and out and out ~= "" then
      if not out:lower():match("%.json$") then out = path_join(out, "status.json") end
      return normalize_path(out)
    end
  elseif reaper.GetUserFileNameForSave then
    local ok, out = reaper.GetUserFileNameForSave(dir..path_sep()..fn, "Choose status.json", ".json")
    if ok and out and out ~= "" then return normalize_path(out) end
  else
    local ok, out = reaper.GetUserInputs("Status path", 1, "Path to status.json:", initial)
    if ok and out and out ~= "" then
      if not out:lower():match("%.json$") then out = path_join(out, "status.json") end
      return normalize_path(out)
    end
  end
  return nil
end

local function browse_for_dir()
  local initial = (INPUT.dir_set ~= "" and INPUT.dir_set) or DIR_SET or (SCRIPT_DIR.."/Setlists")
  local dir = initial
  if has_js_api() then
    local ok, out = reaper.JS_Dialog_BrowseForSaveFile("Choose Setlists folder", dir, "", "Folder\0*\0")
    if ok and out and out ~= "" then
      local only_dir = out:match("^(.*)[/\\].-$") or out
      return normalize_path(only_dir)
    end
  else
    local ok, out = reaper.GetUserInputs("Setlists folder", 1, "Path:", initial)
    if ok and out and out ~= "" then return normalize_path(out) end
  end
  return nil
end

-- ============================================================
-- SECTION 3 — REGIONS & SETLIST I/O
-- ============================================================

local function scan_regions()
  regions = {}
  local _, num_markers, num_regions = reaper.CountProjectMarkers(0)
  local total = (num_markers or 0) + (num_regions or 0)
  for i=0, total-1 do
    local ok, isrgn, pos, rgnend, name, idx, color = reaper.EnumProjectMarkers3(0, i)
    if ok and isrgn then
      regions[#regions+1] = { idx=idx, name=(name~="" and name or ("Region "..idx)), start=pos, fin=rgnend, color=color or 0 }
    end
  end
  table.sort(regions, function(a,b) return a.start < b.start end)
end

local function R(id)
  for _,r in ipairs(regions) do
    if r.idx==id then return r end
  end
end

-- Case/Whitespace-toleranter Lookup
local function normalize_name(nm)
  nm = nm or ""
  nm = nm:gsub("^%s+",""):gsub("%s+$","")
  nm = nm:gsub("%s+"," ")
  return nm:lower()
end
local function R_by_name(name)
  if not name or name == "" then return nil end
  local key = normalize_name(name)
  for _, r in ipairs(regions) do
    if normalize_name(r.name) == key then return r end
  end
  return nil
end

local function selected_region_list()
  local out = {}
  -- regions is already sorted by timeline position, so bulk operations follow
  -- the same natural order regardless of the order in which rows were clicked.
  for _, r in ipairs(regions) do
    if selected_region_indices[r.idx] then out[#out+1] = r end
  end
  return out
end

local function select_region_from_click(position, region_idx)
  local mods = (reaper.ImGui_GetKeyMods and reaper.ImGui_GetKeyMods(ctx)) or 0
  local shift_mask = (reaper.ImGui_Mod_Shift and reaper.ImGui_Mod_Shift()) or 0
  local ctrl_mask = (reaper.ImGui_Mod_Ctrl and reaper.ImGui_Mod_Ctrl()) or 0
  local super_mask = (reaper.ImGui_Mod_Super and reaper.ImGui_Mod_Super()) or 0
  local shift_down = (shift_mask ~= 0) and ((mods & shift_mask) ~= 0)
  -- Accept both Ctrl and Super. On macOS, ReaImGui may map Command to Ctrl
  -- depending on ConfigVar_MacOSXBehaviors.
  local command_down = ((ctrl_mask ~= 0) and ((mods & ctrl_mask) ~= 0))
                    or ((super_mask ~= 0) and ((mods & super_mask) ~= 0))

  if shift_down then
    local anchor = region_selection_anchor or position
    local first, last = math.min(anchor, position), math.max(anchor, position)
    if not command_down then selected_region_indices = {} end
    for i = first, last do
      local r = regions[i]
      if r then selected_region_indices[r.idx] = true end
    end
  elseif command_down then
    if selected_region_indices[region_idx] then
      selected_region_indices[region_idx] = nil
    else
      selected_region_indices[region_idx] = true
    end
    region_selection_anchor = position
  else
    selected_region_indices = {[region_idx] = true}
    region_selection_anchor = position
  end
end

local function clear_region_selection()
  selected_region_indices = {}
  region_selection_anchor = nil
end

-- A divider is a visual setlist item, never a playable REAPER region.
is_divider = function(e) return e and e.type == "divider" end
local function song_count()
  local n = 0
  for _, e in ipairs(setlist.entries) do if not is_divider(e) then n = n + 1 end end
  return n
end
local function find_song_index(from, direction)
  local i = from
  while i >= 1 and i <= #setlist.entries do
    if not is_divider(setlist.entries[i]) then return i end
    i = i + direction
  end
  return nil
end
local function song_number(row)
  local n = 0
  for i = 1, math.min(row, #setlist.entries) do
    if not is_divider(setlist.entries[i]) then n = n + 1 end
  end
  return n
end


-- Return project regions that are not already represented by a song entry
-- in the current setlist. Dividers are ignored; ID lookup falls back to name
-- for legacy setlists whose region indices no longer resolve.
local function project_library_regions()
  local used_ids, used_legacy_names = {}, {}
  for _, entry in ipairs(setlist.entries) do
    if not is_divider(entry) then
      local id = tonumber(entry.region_idx)
      local by_id = id and R(id) or nil
      if by_id then
        used_ids[by_id.idx] = true
      else
        -- Old setlists may contain stale/missing region IDs. In that case,
        -- fall back to the saved name and exclude matching project regions.
        local name = tostring(entry.name or ""):match("^%s*(.-)%s*$")
        if name ~= "" then used_legacy_names[name:lower()] = true end
      end
    end
  end

  local available = {}
  for _, rr in ipairs(regions) do
    local name = tostring(rr.name or ""):lower()
    if not used_ids[rr.idx] and not used_legacy_names[name] then
      available[#available+1] = rr
    end
  end
  return available
end

-- Find the setlist region that actually contains the current play position.
local function get_playing_setlist_region()
  local playing, paused = get_play_state()
  if not playing and not paused then return nil end

  local pos = (reaper.GetPlayPosition and reaper.GetPlayPosition()) or 0
  if ad_hoc_region_idx then
    local adhoc = R(ad_hoc_region_idx)
    if adhoc and pos >= (adhoc.start or 0) and pos < (adhoc.fin or 0) then return adhoc end
  end
  for _, entry in ipairs(setlist.entries) do
    if not is_divider(entry) then
      local r = R(entry.region_idx) or R_by_name(entry.name)
      if r and pos >= (r.start or 0) and pos < (r.fin or 0) then
        return r
      end
    end
  end
  return nil
end

-- The highlighted setlist row is the selected region when playback is stopped.
-- This keeps the Region Clock visible in SHOW mode as long as a song is selected.
local function get_selected_setlist_region()
  local entry = setlist.entries[current]
  if not entry or is_divider(entry) then return nil end
  return R(entry.region_idx) or R_by_name(entry.name)
end

-- Remaining set duration includes future divider durations. During playback,
-- the active song contributes only its unplayed tail; later songs/sections
-- contribute their full duration. A looping current song has no fixed ETA.
local function get_setlist_remaining_estimate()
  local playing, paused = get_play_state()
  local active_region = (playing or paused) and get_playing_setlist_region() or nil
  local active_i = current

  if active_region then
    local current_entry = setlist.entries[current]
    local current_region = current_entry and not is_divider(current_entry)
      and (R(current_entry.region_idx) or R_by_name(current_entry.name)) or nil
    if not current_region or current_region.idx ~= active_region.idx then
      for i, entry in ipairs(setlist.entries) do
        if not is_divider(entry) then
          local rr = R(entry.region_idx) or R_by_name(entry.name)
          if rr and rr.idx == active_region.idx then active_i = i; break end
        end
      end
    end
  end

  if active_i < 1 then active_i = 1 end
  if active_i > #setlist.entries then return 0, false, active_i end

  local remaining = 0
  local active_entry = setlist.entries[active_i]
  local active_loop = active_entry and not is_divider(active_entry) and active_entry.loop == true
  local play_pos = active_region and ((reaper.GetPlayPosition and reaper.GetPlayPosition()) or active_region.start) or nil

  for i = active_i, #setlist.entries do
    local entry = setlist.entries[i]
    if is_divider(entry) then
      remaining = remaining + math.max(0, tonumber(entry.duration_sec) or 0)
    else
      local rr = R(entry.region_idx) or R_by_name(entry.name)
      local dur = region_duration_sec(rr)
      if i == active_i and active_region and rr and rr.idx == active_region.idx then
        remaining = remaining + math.max(0, math.min(dur, (rr.fin or 0) - play_pos))
      else
        remaining = remaining + dur
      end
    end
  end

  return remaining, active_loop, active_i
end

-- ===== Region and divider colors =====
-- ReaImGui uses packed 0xRRGGBBAA colors. REAPER marker colors are opaque RGB
-- native colors, so region alpha is stored separately in project ExtState.
local REGION_ALPHA_EXT_NS = "SetlistManagerRegionAlpha"

local function clamp_byte(v)
  v = math.floor(tonumber(v) or 255)
  if v < 0 then return 0 end
  if v > 255 then return 255 end
  return v
end

local function get_project_region_alpha(region_idx)
  if reaper.GetProjExtState then
    local ok, value = reaper.GetProjExtState(0, REGION_ALPHA_EXT_NS, "region_" .. tostring(region_idx))
    if ok and ok > 0 then return clamp_byte(value) end
  end
  return 255
end

local function set_project_region_alpha(region_idx, alpha)
  if reaper.SetProjExtState then
    reaper.SetProjExtState(0, REGION_ALPHA_EXT_NS, "region_" .. tostring(region_idx), tostring(clamp_byte(alpha)))
  end
end

local function native_color_to_imgui(color, alpha)
  if not color or color == 0 then
    return ((0x80 << 24) | (0x80 << 16) | (0x80 << 8) | clamp_byte(alpha or 255))
  end
  local r, g, b = reaper.ColorFromNative(color)
  return (((r or 0) & 0xFF) << 24)
       | (((g or 0) & 0xFF) << 16)
       | (((b or 0) & 0xFF) << 8)
       | clamp_byte(alpha or 255)
end

local function imgui_color_to_native(color)
  -- ReaImGui ColorEdit4 returns 0xRRGGBBAA. REAPER marker colors do not
  -- support alpha, so only RGB is passed to ColorToNative.
  local r = (color >> 24) & 0xFF
  local g = (color >> 16) & 0xFF
  local b = (color >> 8) & 0xFF
  return reaper.ColorToNative(r, g, b) | 0x1000000
end

local function set_region_color(r, imgui_color)
  if not r or not reaper.SetProjectMarker3 then return false end
  local native = imgui_color_to_native(imgui_color)
  local ok = reaper.SetProjectMarker3(0, r.idx, true, r.start, r.fin, r.name or "", native)
  -- Save alpha independently even when RGB did not change (alpha-only edit).
  set_project_region_alpha(r.idx, imgui_color & 0xFF)
  if ok then
    r.color = native
    if reaper.UpdateArrange then reaper.UpdateArrange() end
    if reaper.UpdateTimeline then reaper.UpdateTimeline() end
  end
  return ok
end

local function color_picker_flags()
  local flags = 0
  if reaper.ImGui_ColorEditFlags_NoInputs then flags = flags | reaper.ImGui_ColorEditFlags_NoInputs() end
  if reaper.ImGui_ColorEditFlags_NoLabel then flags = flags | reaper.ImGui_ColorEditFlags_NoLabel() end
  -- Show the alpha gradient in the popup and a checkerboard-aware preview.
  if reaper.ImGui_ColorEditFlags_AlphaBar then flags = flags | reaper.ImGui_ColorEditFlags_AlphaBar() end
  if reaper.ImGui_ColorEditFlags_AlphaPreviewHalf then flags = flags | reaper.ImGui_ColorEditFlags_AlphaPreviewHalf() end
  return flags
end

local COLOR_EDIT_BUFFER, COLOR_EDIT_LAST_NATIVE = {}, {}
local function draw_region_color_picker(r, suffix)
  if not r or not reaper.ImGui_ColorEdit4 then return end
  local key = tostring(r.idx) .. (suffix or "")
  local alpha = get_project_region_alpha(r.idx)
  local current_color = native_color_to_imgui(r.color, alpha)
  local state_token = tostring(r.color or 0) .. ":" .. tostring(alpha)
  if COLOR_EDIT_BUFFER[key] == nil or COLOR_EDIT_LAST_NATIVE[key] ~= state_token then
    COLOR_EDIT_BUFFER[key] = current_color
  end
  COLOR_EDIT_LAST_NATIVE[key] = state_token
  local changed, color = reaper.ImGui_ColorEdit4(ctx, "##region_color_"..key, COLOR_EDIT_BUFFER[key], color_picker_flags())
  if changed then
    COLOR_EDIT_BUFFER[key] = color
    set_region_color(r, color)
  end
end

local BULK_REGION_COLOR_BUFFER, BULK_REGION_COLOR_KEY, BULK_REGION_COLOR_TOKEN
local function draw_selected_regions_color_picker(selected)
  if #selected < 2 or not reaper.ImGui_ColorEdit4 then return end
  local ids, tokens = {}, {}
  for _, r in ipairs(selected) do
    ids[#ids+1] = tostring(r.idx)
    tokens[#tokens+1] = tostring(r.idx)..":"..tostring(r.color or 0)..":"..tostring(get_project_region_alpha(r.idx))
  end
  local key = table.concat(ids, ",")
  local token = table.concat(tokens, "|")
  if BULK_REGION_COLOR_BUFFER == nil or BULK_REGION_COLOR_KEY ~= key or BULK_REGION_COLOR_TOKEN ~= token then
    local first = selected[1]
    BULK_REGION_COLOR_BUFFER = native_color_to_imgui(first.color, get_project_region_alpha(first.idx))
  end
  BULK_REGION_COLOR_KEY = key
  BULK_REGION_COLOR_TOKEN = token

  local changed, color = reaper.ImGui_ColorEdit4(ctx, "##bulk_region_color", BULK_REGION_COLOR_BUFFER, color_picker_flags())
  if changed then
    BULK_REGION_COLOR_BUFFER = color & 0xFFFFFFFF
    for _, r in ipairs(selected) do set_region_color(r, BULK_REGION_COLOR_BUFFER) end
    local updated = {}
    for _, r in ipairs(selected) do
      updated[#updated+1] = tostring(r.idx)..":"..tostring(r.color or 0)..":"..tostring(get_project_region_alpha(r.idx))
    end
    BULK_REGION_COLOR_TOKEN = table.concat(updated, "|")
  end
end

-- Divider colors are stored directly as ReaImGui 0xRRGGBBAA values.
-- Older ColorEdit4 values stay packed RGBA; the two historical default encodings become opaque #404040.
local DIVIDER_COLOR_EDIT_BUFFER = {}
local function divider_imgui_color(e)
  local c = math.floor(tonumber(e and e.color) or 0x404040)
  if c < 0 then c = c & 0xFFFFFFFF end
  if e and e.color_rgba then return c & 0xFFFFFFFF end
  -- The previous default appeared both as legacy #404040 and as 0xFF404040.
  if c == 0x404040 or c == 0xFF404040 then
    return 0x404040FF
  end
  -- Older versions wrote ColorEdit4 values directly. Preserve those packed
  -- RGBA values, including low-valued/transparent colors. Other legacy
  -- 24-bit RGB values can be upgraded by marking the setlist color format.
  if c <= 0xFFFFFF then
    return c & 0xFFFFFFFF
  end
  return c & 0xFFFFFFFF
end

local function draw_divider_color_picker(e)
  if not e or not reaper.ImGui_ColorEdit4 then return end
  local key = tostring(e)
  local color = divider_imgui_color(e)
  if DIVIDER_COLOR_EDIT_BUFFER[key] == nil then
    DIVIDER_COLOR_EDIT_BUFFER[key] = color
  end
  local changed, new_color = reaper.ImGui_ColorEdit4(ctx, "##section_color_"..key, DIVIDER_COLOR_EDIT_BUFFER[key], color_picker_flags())
  if changed then
    new_color = new_color & 0xFFFFFFFF
    DIVIDER_COLOR_EDIT_BUFFER[key] = new_color
    e.color = new_color
    e.color_rgba = true
  end
end

local function unpack_rgba(color)
  return (color >> 24) & 0xFF, (color >> 16) & 0xFF, (color >> 8) & 0xFF, color & 0xFF
end

local function blend_rgba_over(fg, bg)
  local fr, fg_g, fb, fa = unpack_rgba(fg)
  local br, bg_g, bb, ba = unpack_rgba(bg)
  local a = fa / 255
  local ba_n = ba / 255
  local out_a = a + ba_n * (1 - a)
  if out_a <= 0 then return 0, 0, 0 end
  local function channel(f, b)
    return math.floor((f * a + b * ba_n * (1 - a)) / out_a + 0.5)
  end
  return channel(fr, br), channel(fg_g, bg_g), channel(fb, bb)
end

local function get_style_rgba(color_getter, fallback)
  if reaper.ImGui_GetColor and color_getter then
    local ok, color = pcall(reaper.ImGui_GetColor, ctx, color_getter())
    if ok and type(color) == "number" then return color end
  end
  return fallback
end

local function get_table_background_rgba()
  local window_bg = get_style_rgba(reaper.ImGui_Col_WindowBg,
    (theme == "Light") and 0xF0F0F0FF or 0x202124FF)
  -- RowBg is usually transparent, but blend it over WindowBg to cover themes
  -- where the table rows have their own background tint.
  local row_bg = get_style_rgba(reaper.ImGui_Col_TableRowBg, 0x00000000)
  local r, g, b = blend_rgba_over(row_bg, window_bg)
  return (r << 24) | (g << 16) | (b << 8) | 0xFF
end

local function push_contrast_text_color(background_rgba)
  if not (reaper.ImGui_PushStyleColor and reaper.ImGui_Col_Text) then return false end
  local r, g, b = blend_rgba_over(background_rgba, get_table_background_rgba())
  local luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
  -- Both values are fully opaque in ReaImGui's 0xRRGGBBAA representation.
  local text_color = (luminance >= 145) and 0x000000FF or 0xFFFFFFFF
  reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Text(), text_color)
  return true
end

local function push_divider_text_color(e)
  return push_contrast_text_color(divider_imgui_color(e))
end

local function pop_divider_text_color(pushed)
  if pushed and reaper.ImGui_PopStyleColor then
    pcall(reaper.ImGui_PopStyleColor, ctx, 1)
  end
end

local function region_row_imgui_color(r, is_current)
  local region_color = nil
  if r and r.color and r.color ~= 0 then
    region_color = native_color_to_imgui(r.color, get_project_region_alpha(r.idx))
  end

  if is_current then
    -- Always add a strong, consistent selection accent on top of the region
    -- color. Previously custom region colors masked the current-row highlight.
    local base = region_color or get_table_background_rgba()
    local br, bg, bb = blend_rgba_over(base, get_table_background_rgba())
    local opaque_base = (br << 24) | (bg << 16) | (bb << 8) | 0xFF
    local accent = (theme == "Light") and 0x2876D8C0 or 0x2388E8C8
    local sr, sg, sb = blend_rgba_over(accent, opaque_base)
    return (sr << 24) | (sg << 16) | (sb << 8) | 0xFF
  end

  return region_color
end

local function set_region_selection_row_background(is_selected)
  if not is_selected or not reaper.ImGui_TableSetBgColor then return end
  local accent = (theme == "Light") and 0x3B83D86A or 0x3989E86A
  local target0 = reaper.ImGui_TableBgTarget_RowBg0 and reaper.ImGui_TableBgTarget_RowBg0() or 1
  reaper.ImGui_TableSetBgColor(ctx, target0, accent)
end

local function set_divider_row_background(e)
  if not e or not reaper.ImGui_TableSetBgColor then return end
  local color = divider_imgui_color(e)
  local target0 = reaper.ImGui_TableBgTarget_RowBg0 and reaper.ImGui_TableBgTarget_RowBg0() or 1
  -- Set only RowBg0. Adding RowBg1 and CellBg as well would composite the
  -- same semi-transparent color multiple times and change its visible value.
  reaper.ImGui_TableSetBgColor(ctx, target0, color)
end

local function setlist_row_background(r, is_current)
  if not reaper.ImGui_TableSetBgColor then return end
  local row_color = region_row_imgui_color(r, is_current)
  if not row_color then return end
  local target0 = reaper.ImGui_TableBgTarget_RowBg0 and reaper.ImGui_TableBgTarget_RowBg0() or 1
  reaper.ImGui_TableSetBgColor(ctx, target0, row_color)
end

local function push_region_row_text_color(r, is_current)
  local row_color = region_row_imgui_color(r, is_current)
  if not row_color then return false end
  return push_contrast_text_color(row_color)
end

local function refresh_files()
  files = {}
  ensure_dir(DIR_SET)
  local i=0
  while true do
    local fn = reaper.EnumerateFiles(DIR_SET, i); if not fn then break end
    if fn:match("%.reaplaylist%.txt$") then files[#files+1]=fn end
    i=i+1
  end
  table.sort(files)
  if selected_set_file > #files then selected_set_file = #files end
  if selected_set_file < 1 then selected_set_file = (#files>0) and 1 or 0 end
end

V271.serialize_setlist_content = function(name, entries)
  local t = {"# " .. tostring(name or "My Set"), "# COLORFORMAT=RGBA"}
  for _, e in ipairs(entries or {}) do
    if is_divider(e) then
      local title = (e.title or "SECTION"):gsub("[\r\n]", " "):gsub(";", ",")
      local subtitle = (e.subtitle or ""):gsub("[\r\n]", " "):gsub(";", ",")
      t[#t+1] = string.format("@DIVIDER;%s;%s;%d;%d", title, subtitle,
        tonumber(e.color) or 0,
        math.floor(math.max(0, tonumber(e.duration_sec) or 0) + 0.5))
    else
      local rr = R(e.region_idx) or R_by_name(e.name)
      local nm_safe = (e.name or (rr and rr.name) or ""):gsub("[\r\n]", " "):gsub(";", ",")
      t[#t+1] = string.format("%d;%d;%s;%d", e.region_idx or -1, (e.continue ~= false) and 1 or 0, nm_safe, e.loop and 1 or 0)
    end
  end
  return table.concat(t, "\n")
end

V271.serialize_setlist = function()
  return V271.serialize_setlist_content(setlist.name, setlist.entries)
end

V271.set_project_ext_value = function(key, value)
  if V271.active_project and reaper.SetProjExtState then
    pcall(reaper.SetProjExtState, V271.active_project, V271.PROJECT_EXT_NS, key, tostring(value or ""))
  end
end

V271.snapshot_setlist = function()
  return tostring(setlist.name or "My Set") .. "\n" .. V271.serialize_setlist() .. "\n# CURRENT_ROW=" .. tostring(current or 1)
end

local function save_set()
  if #setlist.entries == 0 then reaper.MB(L("Setlist is empty."), L("Save"), 0) return end
  local ok, nm = reaper.GetUserInputs(L("Save Setlist"), 1, L("Name")..":", setlist.name or "Set")
  if not ok or nm == "" then return end
  setlist.name = nm
  local filename = (nm:gsub("[^%w%-%._ ]", "_") .. ".reaplaylist.txt")
  local path = path_join(DIR_SET, filename)
  if writef(path, V271.serialize_setlist()) then
    refresh_files()
    for i, fn in ipairs(files) do if fn == filename then selected_set_file = i; break end end
    V271.set_project_ext_value("selected_setlist_file", filename)
    V271.last_saved_snapshot = V271.snapshot_setlist()
    V271.recovery_pending_snapshot = nil
    V271.recovery_pending_since = nil
    local rp = V271.active_project_id and path_join(V271.RECOVERY_DIR, V271.active_project_id .. ".recovery.txt") or nil
    if rp then os.remove(rp) end
  end
end

V271.parse_setlist_text = function(txt, fallback_name)
  local entries = {}
  if not txt or txt == "" then return entries end
  local divider_colors_are_rgba = txt:find("# COLORFORMAT=RGBA", 1, true) ~= nil
  for line in txt:gmatch("[^\r\n]+") do
    if line:match("^@DIVIDER;") then
      local parts = {}
      for part in (line .. ";"):gmatch("([^;]*);") do parts[#parts+1] = part end
      local title = parts[2] or "SECTION"
      local subtitle = parts[3] or ""
      local parsed_color = tonumber(parts[4])
      if parsed_color == nil then parsed_color = divider_colors_are_rgba and 0x404040FF or 0x404040 end
      local divider_duration = math.max(0, tonumber(parts[5]) or 0)
      local is_rgba = divider_colors_are_rgba or (parsed_color > 0xFFFFFF and parsed_color ~= 0xFF404040)
      entries[#entries+1] = {type="divider", title=title, subtitle=subtitle,
        color=parsed_color, color_rgba=is_rgba, duration_sec=divider_duration}
    elseif not line:match("^#") and line:find(";") then
      local parts = {}
      for part in (line .. ";"):gmatch("([^;]*);") do parts[#parts+1] = part end
      local ridx = tonumber(parts[1] or "")
      local cont = (parts[2] == "1" or parts[2] == "true")
      local name = (parts[3] and parts[3] ~= "") and parts[3] or nil
      local loop = (parts[4] == "1" or parts[4] == "true")
      if ridx then entries[#entries+1] = {region_idx=ridx, continue=cont, name=name, loop=loop} end
    end
  end
  return entries
end

local function load_set_by_index(i)
  if i < 1 or i > #files then return end
  local fn = files[i]
  local txt = readf(path_join(DIR_SET, fn)); if not txt then return end
  local nm = fn:gsub("%.reaplaylist%.txt$", "")
  local entries = V271.parse_setlist_text(txt, nm)
  if #entries > 0 then
    setlist = {name=nm, entries=entries}
    SECTION_DURATION_BUFFER = {}
    current = find_song_index(1, 1) or 1
    selected_set_file = i
    V271.set_project_ext_value("selected_setlist_file", fn)
    V271.last_saved_snapshot = V271.snapshot_setlist()
    V271.recovery_pending_snapshot = nil
    V271.recovery_pending_since = nil
  end
end

local function delete_set_by_index(i)
  if i < 1 or i > #files then return end
  local removed = files[i]
  os.remove(path_join(DIR_SET, removed))
  local selected_ext = ""
  if V271.active_project and reaper.GetProjExtState then
    local _, saved_filename = reaper.GetProjExtState(V271.active_project, V271.PROJECT_EXT_NS, "selected_setlist_file")
    selected_ext = saved_filename or ""
  end
  if removed == selected_ext then
    V271.set_project_ext_value("selected_setlist_file", "")
    setlist = {name="My Set", entries={}}
    current = 1
    V271.last_saved_snapshot = V271.snapshot_setlist()
  end
  refresh_files()
end

V271.get_project_id = function(proj)
  if not proj then return "unknown-project" end
  if not reaper.GetProjExtState or not reaper.SetProjExtState then
    local seed = (V271.active_project_path and V271.active_project_path ~= "") and V271.active_project_path or tostring(proj)
    local hash = 2166136261
    for i = 1, #seed do hash = ((hash ~ seed:byte(i)) * 16777619) & 0xFFFFFFFF end
    return string.format("fallback-%08x", hash)
  end
  local rv, id = reaper.GetProjExtState(proj, V271.PROJECT_EXT_NS, "project_id")
  if rv > 0 and id and id ~= "" then return id:gsub("[^%w%-_]", "") end
  local generated = (reaper.genGuid and reaper.genGuid("")) or (tostring(os.time()) .. "_" .. tostring(math.floor((reaper.time_precise and reaper.time_precise() or os.clock()) * 100000)))
  generated = tostring(generated):gsub("[^%w%-_]", "")
  reaper.SetProjExtState(proj, V271.PROJECT_EXT_NS, "project_id", generated)
  return generated
end

V271.recovery_file_path = function()
  if not V271.active_project_id then return nil end
  ensure_dir(V271.RECOVERY_DIR)
  -- Project ExtState IDs are copied by REAPER when a project is duplicated
  -- with Save As. Add a path fingerprint so two copies of the same template
  -- cannot write to the same recovery file. Unsaved projects use their unique
  -- in-memory project ID and become stable after the first project save.
  local path = tostring(V271.active_project_path or "")
  local hash = 2166136261
  for i = 1, #path do
    hash = ((hash ~ path:byte(i)) * 16777619) & 0xFFFFFFFF
  end
  local path_suffix = (path ~= "") and ("_" .. string.format("%08x", hash)) or ""
  return path_join(V271.RECOVERY_DIR, V271.active_project_id .. path_suffix .. ".recovery.txt")
end

V271.write_recovery_file = function(force)
  if not V271.active_project_id or not V271.active_project or V271.first_project_setup_pending then return false end
  local snap = V271.snapshot_setlist()
  if V271.last_saved_snapshot and snap == V271.last_saved_snapshot then
    local old = V271.recovery_file_path(); if old then os.remove(old) end
    V271.recovery_pending_snapshot, V271.recovery_pending_since = nil, nil
    return false
  end
  local t = now()
  if snap ~= V271.recovery_pending_snapshot then
    V271.recovery_pending_snapshot = snap
    V271.recovery_pending_since = t
    if not force then return false end
  end
  if not force and (not V271.recovery_pending_since or (t - V271.recovery_pending_since) < V271.RECOVERY_DEBOUNCE) then return false end
  local path = V271.recovery_file_path()
  if not path then return false end
  local recovery_text = V271.serialize_setlist() .. "\n# SETLIST MANAGER RECOVERY 2.7.1\n# PROJECT_ID=" .. V271.active_project_id .. "\n# CURRENT_ROW=" .. tostring(current or 1)
  local ok = writef(path, recovery_text)
  if ok then V271.recovery_pending = true end
  return ok
end

V271.recovery_tick = function(force)
  if force then return V271.write_recovery_file(true) end
  if now() - V271.recovery_last_check < 0.5 then return end
  V271.recovery_last_check = now()
  return V271.write_recovery_file(false)
end

V271.check_recovery_for_project = function()
  V271.recovery_data_pending = nil
  V271.recovery_pending = false
  V271.recovery_popup_opened = false
  local path = V271.recovery_file_path()
  local txt = path and readf(path) or nil
  if not txt then
    V271.last_saved_snapshot = V271.snapshot_setlist()
    V271.recovery_pending_snapshot, V271.recovery_pending_since = nil, nil
    return
  end
  local nm = txt:match("^# ([^\r\n]+)") or "Recovered Set"
  local entries = V271.parse_setlist_text(txt, nm)
  local recovered_current = tonumber(txt:match("# CURRENT_ROW=(%d+)")) or 1
  local candidate = V271.serialize_setlist_content(nm, entries) .. "\n# CURRENT_ROW=" .. tostring(recovered_current)
  local baseline = V271.serialize_setlist_content(setlist.name, setlist.entries) .. "\n# CURRENT_ROW=" .. tostring(current or 1)
  if candidate ~= baseline then
    V271.recovery_data_pending = {name=nm, entries=entries, path=path, current=recovered_current}
    V271.recovery_pending = true
  else
    os.remove(path)
    V271.last_saved_snapshot = V271.snapshot_setlist()
  end
end

V271.load_saved_set_for_project = function()
  local filename = ""
  if V271.active_project and reaper.GetProjExtState then
    local _, saved_filename = reaper.GetProjExtState(V271.active_project, V271.PROJECT_EXT_NS, "selected_setlist_file")
    filename = saved_filename or ""
  end
  if filename ~= "" then
    for i, fn in ipairs(files) do
      if fn == filename then load_set_by_index(i); return true end
    end
  end
  setlist = {name="My Set", entries={}}
  current = 1
  selected_set_file = (#files > 0) and 1 or 0
  V271.last_saved_snapshot = V271.snapshot_setlist()
  return false
end

V271.set_active_project_folder = function(proj, folder)
  folder = normalize_path(folder or DIR_SET_DEFAULT)
  DIR_SET = folder
  if proj and reaper.SetProjExtState then
    reaper.SetProjExtState(proj, V271.PROJECT_EXT_NS, "setlist_folder", folder)
  end
  ensure_dir(DIR_SET)
  refresh_files()
  INPUT.dir_set = DIR_SET
end

V271.activate_project_context = function(proj, initial)
  if not proj then return end
  if V271.active_project and V271.active_project ~= proj then V271.recovery_tick(true) end
  V271.active_project = proj
  local _, project_path = reaper.EnumProjects(-1, "")
  V271.active_project_path = project_path or ""
  V271.active_project_id = V271.get_project_id(proj)
  V271.last_project_state_count = reaper.GetProjectStateChangeCount and reaper.GetProjectStateChangeCount(proj) or -1
  selected_region_indices = {}
  region_selection_anchor = nil
  ad_hoc_region_idx = nil
  project_library_filter = ""

  local folder = nil
  if V271.USE_GLOBAL_SETLIST_FOLDER then
    folder = V271.GLOBAL_DIR_SET
  else
    local rv, saved_folder = 0, ""
    if reaper.GetProjExtState then rv, saved_folder = reaper.GetProjExtState(proj, V271.PROJECT_EXT_NS, "setlist_folder") end
    if rv > 0 and saved_folder and saved_folder ~= "" then
      folder = normalize_path(saved_folder)
    elseif V271.LEGACY_MIGRATION_PATH and V271.LEGACY_MIGRATION_PATH ~= "" then
      folder = normalize_path(V271.LEGACY_MIGRATION_PATH)
      reaper.SetProjExtState(proj, V271.PROJECT_EXT_NS, "setlist_folder", folder)
      V271.LEGACY_MIGRATION_PATH = nil
    end
  end

  if folder then
    DIR_SET = normalize_path(folder)
    ensure_dir(DIR_SET)
    refresh_files()
    scan_regions()
    V271.regions_dirty = false
    V271.load_saved_set_for_project()
    V271.check_recovery_for_project()
    V271.first_project_setup_pending = false
  else
    DIR_SET = DIR_SET_DEFAULT
    ensure_dir(DIR_SET)
    refresh_files()
    scan_regions()
    V271.regions_dirty = false
    setlist = {name="My Set", entries={}}
    current = 1
    selected_set_file = (#files > 0) and 1 or 0
    V271.last_saved_snapshot = V271.snapshot_setlist()
    V271.recovery_pending_snapshot, V271.recovery_pending_since = nil, nil
    V271.first_project_setup_pending = true
    V271.first_project_setup_opened = false
    V271.quick_start_path = DIR_SET_DEFAULT
    V271.quick_start_use_global = false
  end
  INPUT.dir_set = DIR_SET
  INPUT.use_global_setlist_folder = V271.USE_GLOBAL_SETLIST_FOLDER
  INPUT.set_name = setlist.name or "My Set"
  settings_needs_apply = false
end

V271.finish_first_project_setup = function()
  local folder = normalize_path(V271.quick_start_path)
  if folder == "" then return false end
  if V271.quick_start_use_global then
    V271.GLOBAL_DIR_SET = folder
    V271.USE_GLOBAL_SETLIST_FOLDER = true
    DIR_SET = folder
    mark_settings_dirty()
  else
    V271.USE_GLOBAL_SETLIST_FOLDER = false
    V271.set_active_project_folder(V271.active_project, folder)
    mark_settings_dirty()
  end
  ensure_dir(DIR_SET)
  refresh_files()
  V271.load_saved_set_for_project()
  V271.check_recovery_for_project()
  V271.first_project_setup_pending = false
  V271.first_project_setup_opened = false
  INPUT.dir_set = DIR_SET
  INPUT.use_global_setlist_folder = V271.USE_GLOBAL_SETLIST_FOLDER
  save_settings(true)
  return true
end

V271.check_project_and_regions = function()
  local proj, project_path = reaper.EnumProjects(-1, "")
  if proj and proj ~= V271.active_project then
    V271.activate_project_context(proj, false)
    return
  end
  if not proj then return end

  -- Save As can change the active file path without changing the ReaProject
  -- pointer. Flush and move the recovery snapshot so the new file keeps its
  -- recovery while an older copy with the same Project ExtState ID stays apart.
  project_path = project_path or ""
  if project_path ~= V271.active_project_path then
    V271.recovery_tick(true)
    local old_recovery_path = V271.recovery_file_path()
    local old_recovery_text = old_recovery_path and readf(old_recovery_path) or nil
    V271.active_project_path = project_path
    local new_recovery_path = V271.recovery_file_path()
    if old_recovery_text and new_recovery_path and new_recovery_path ~= old_recovery_path then
      writef(new_recovery_path, old_recovery_text)
      os.remove(old_recovery_path)
    end
  end

  local t = now()
  if t - V271.last_project_check < V271.PROJECT_SCAN_INTERVAL then return end
  V271.last_project_check = t
  local state_count = reaper.GetProjectStateChangeCount and reaper.GetProjectStateChangeCount(proj) or V271.last_project_state_count
  if state_count ~= V271.last_project_state_count then
    V271.last_project_state_count = state_count
    V271.regions_dirty = true
  end
  if mode == "EDIT" and V271.regions_dirty then
    scan_regions()
    for idx in pairs(selected_region_indices) do
      if not R(idx) then selected_region_indices[idx] = nil end
    end
    region_selection_anchor = nil
    V271.regions_dirty = false
  end
end


-- ============================================================
-- SECTION 4 — PLAYBACK, ENGINE & A/B-SYNC
-- ============================================================

local function play_entry(e)
  if not e then return end
  ad_hoc_region_idx = nil
  suppress_stopped_end_check = false
  local r = (R(e.region_idx) or R_by_name(e.name)); if not r then return end
  local playing, paused = get_play_state()
  local pos = (reaper.GetPlayPosition and reaper.GetPlayPosition()) or reaper.GetCursorPosition()
  if paused or not playing then
    pos = reaper.GetCursorPosition()
  end

  if pos >= r.start and pos < (r.fin - TIME_EPS) then
    if paused then
      reaper.OnPauseButton() -- Resume play
    elseif not playing then
      reaper.OnPlayButton()
    end
  else
    reaper.SetEditCurPos(r.start, true, true)
    if paused then
      reaper.OnPauseButton()
    elseif not playing then
      reaper.OnPlayButton()
    end
  end
  is_playing = true
end

local function play_selected_setlist_song()
  local target = find_song_index(current, 1) or find_song_index(current, -1)
  if not target then return false end
  current = target
  local entry = setlist.entries[current]
  if not entry then return false end
  play_entry(entry)
  return true
end

local function stop_play()
  reaper.OnStopButton()
  is_playing = false
  if ad_hoc_region_idx then suppress_stopped_end_check = true end
  ad_hoc_region_idx = nil
end

-- Play an arbitrary project region without inserting it into the show setlist.
-- When it ends, the transport stops and the setlist selection remains unchanged.
local function play_library_region(region_idx)
  local rr = R(tonumber(region_idx))
  if not rr then return false end
  local playing, paused = get_play_state()
  suppress_stopped_end_check = false
  reaper.SetEditCurPos(rr.start, true, true)
  if paused then
    reaper.OnPauseButton() -- resume from the selected library region
  elseif not playing then
    reaper.OnPlayButton()
  end
  is_playing = true
  ad_hoc_region_idx = rr.idx
  return true
end

local function cue_entry(e)
  if not e then return end
  local r = (R(e.region_idx) or R_by_name(e.name)); if not r then return end
  reaper.SetEditCurPos(r.start, true, false)
end

local function goto_i(i, autoplay)
  suppress_stopped_end_check = false
  if #setlist.entries == 0 then current = 1 return end
  local target = find_song_index(math.max(1, math.min(i, #setlist.entries)), 1)
  if not target then target = find_song_index(math.max(1, math.min(i, #setlist.entries)), -1) end
  if not target then current = 1 return end
  current = target
  if autoplay then play_entry(setlist.entries[current]) else cue_entry(setlist.entries[current]) end
end

local function next_song(force_play)
  local target = find_song_index(current + 1, 1)
  if target then goto_i(target, force_play or is_playing)
  elseif is_playing then stop_play() end
end
local function prev_song(force_play)
  local target = find_song_index(current - 1, -1)
  if target then goto_i(target, force_play or is_playing)
  else
    local first = find_song_index(1, 1)
    if first then goto_i(first, force_play or is_playing) end
  end
end

-- >>> PATCH: status_build() schreibt HUD-Werte in die JSON
local function status_build()
  local e = setlist.entries[current]
  local playing, paused = get_play_state()
  local selected_r = e and not is_divider(e) and (R(e.region_idx) or R_by_name(e.name)) or nil
  local playing_r = (playing or paused) and get_playing_setlist_region() or nil
  local r = playing_r or selected_r
  local ad_hoc_active = (ad_hoc_region_idx ~= nil) and playing_r ~= nil and playing_r.idx == ad_hoc_region_idx

  local next_i = find_song_index(current + 1, 1)
  local next_e = next_i and setlist.entries[next_i]
  local next_name = ""
  if next_e then
    local next_r = R(next_e.region_idx) or R_by_name(next_e.name)
    next_name = (next_r and next_r.name) or next_e.name or ""
  end

  local continue_flag = (e and not is_divider(e) and e.continue ~= false) or false
  local loop_flag = (e and not is_divider(e) and e.loop == true) or false

  -- Total / elapsed / remaining. Divider durations are part of the show schedule.
  local pos = reaper.GetPlayPosition() or 0
  local _, total = setlist_total_minutes()
  local remaining, active_loop = get_setlist_remaining_estimate()
  remaining = math.max(0, math.min(total, tonumber(remaining) or total))
  local elapsed = math.max(0, total - remaining)
  local eta_epoch = os.time() + math.floor(remaining + 0.5)
  if ad_hoc_active then remaining = 0 end -- don't publish a misleading set ETA during a one-off library track

  local region_elapsed = 0
  if r then
    local clock_pos = (playing or paused) and pos or ((reaper.GetCursorPosition and reaper.GetCursorPosition()) or pos)
    region_elapsed = math.max(0, math.min(region_duration_sec(r), clock_pos - (r.start or 0)))
  end

  -- Publish the setlist as structured data for the responsive Web SHOW page.
  local web_entries = {}
  local song_no = 0
  for row, entry in ipairs(setlist.entries) do
    if is_divider(entry) then
      web_entries[#web_entries+1] = {
        type="section", row=row,
        title=entry.title or "SECTION",
        subtitle=entry.subtitle or "",
        duration_sec=math.max(0, tonumber(entry.duration_sec) or 0),
        duration_text=format_section_duration(entry.duration_sec or 0),
        current=(row == current)
      }
    else
      song_no = song_no + 1
      local rr = R(entry.region_idx) or R_by_name(entry.name)
      web_entries[#web_entries+1] = {
        type="song", row=row, song_number=song_no,
        name=(rr and rr.name) or entry.name or ("Song " .. tostring(song_no)),
        duration_sec=region_duration_sec(rr),
        current=(row == current),
        loop=(entry.loop == true),
        continue=(entry.continue ~= false)
      }
    end
  end

  local web_library = {}
  local available_library_regions = project_library_regions()
  for _, rr in ipairs(available_library_regions) do
    web_library[#web_library+1] = {
      idx=rr.idx, name=rr.name or ("Region " .. tostring(rr.idx)),
      duration_sec=region_duration_sec(rr)
    }
  end
  local library_empty_reason = (#regions == 0) and "no_regions"
    or ((#available_library_regions == 0) and "all_assigned" or "")

  return {
    set=setlist.name or "", language=UI_LANG, index=song_number(current), total=song_count(),
    current_row=current,
    playing=playing, paused=paused,
    region_name=r and r.name or "", region_idx=r and r.idx or -1,
    region_elapsed_sec=region_elapsed,
    next_region_name=next_name, continue_flag=continue_flag, loop_flag=loop_flag,
    status=(playing and "play") or (paused and "pause") or "stop",
    ts=now(), playpos=pos,
    total_sec=total, remaining_sec=remaining,
    eta_epoch=eta_epoch, eta_local=ad_hoc_active and "" or os.date("%H:%M", eta_epoch),
    eta_unavailable=ad_hoc_active, ad_hoc=ad_hoc_active,
    loop_active=(active_loop == true),
    entries=web_entries, library=web_library,
    library_empty_reason=library_empty_reason
  }
end

local function status_write()
  local t=now(); if t-last_write<WRITE_IVL then return end; last_write=t
  local tmp_path = PATH_STATUS .. ".tmp"
  local ok, data = pcall(status_build)
  if ok then
    local encoded = json_of(data)
    -- Live, non-persistent ExtState is exposed to REAPER Web Remote.
    -- The web page polls this key; the existing SetlistMgrRemote/cmd key
    -- remains the command channel consumed by handle_remote().
    if reaper.SetExtState then
      pcall(reaper.SetExtState, "SetlistMgrWeb", "status", encoded, false)
    end
    if writef(tmp_path, encoded) then
      if is_windows() then os.remove(PATH_STATUS) end
      pcall(os.rename, tmp_path, PATH_STATUS)
    end
  end
end

-- Stabilere End-Erkennung + Continue-Logik
local function engine()
  local e = setlist.entries[current]
  local playing, paused = get_play_state()
  if ad_hoc_region_idx then
    local adhoc = R(ad_hoc_region_idx)
    if (playing or paused) and adhoc then
      -- Keep the one-off region active while paused; only stop at its end while playing.
      if playing then
        local pos = reaper.GetPlayPosition() or 0
        if pos >= (adhoc.fin - TIME_EPS) then stop_play() end
      end
      return
    elseif not playing and not paused then
      ad_hoc_region_idx = nil
      suppress_stopped_end_check = true
    end
  end
  if e and not is_divider(e) and playing then
    local r = R(e.region_idx) or R_by_name(e.name)
    if r then
      local pos = reaper.GetPlayPosition() or 0
      -- Lag-resistenter Check: Grenzübergang erkannt
      if last_play_pos < (r.fin - TIME_EPS) and pos >= (r.fin - TIME_EPS) and pos <= (r.fin + 2.0) then
        if e.loop then
          -- Seamless loop: Playcursor an den Start der Region zurücksetzen
          reaper.SetEditCurPos(r.start, true, true)
          return
        elseif e.continue ~= false then
          -- Continue ON: direkt den nächsten Eintrag starten (falls vorhanden)
          if find_song_index(current + 1, 1) then
            next_song(true)
            return
          else
            stop_play()
            return
          end
        else
          -- Continue OFF: auf den nächsten Eintrag springen, aber NICHT starten
          if current < #setlist.entries then
            goto_i(current + 1, false) -- selektieren & Cursor setzen
          end
          stop_play()
          return
        end
      end
    end
  end

  -- >>> FIX: auch wenn REAPER bereits gestoppt hat, aber Cursor am Ende steht,
  --          still move to the next region, falls Continue OFF.
  if not playing and suppress_stopped_end_check then return end
  if not playing and #setlist.entries > 0 then
    local e2 = setlist.entries[current]
    if e2 and not is_divider(e2) and e2.continue == false then
      local r2 = R(e2.region_idx) or R_by_name(e2.name)
      if r2 then
        local pos = (reaper.GetCursorPosition and reaper.GetCursorPosition()) or (reaper.GetPlayPosition() or 0)
        if pos >= (r2.fin - TIME_EPS) and pos <= (r2.fin + 1.0) and find_song_index(current + 1, 1) then
          goto_i(current + 1, false) -- selektieren & Cursor setzen, kein Autoplay
        end
      end
    end
  end
end


-- ============================================================
-- SECTION 5 — REMOTE/MIDI (ExtState)
-- ============================================================

local function handle_remote()
  local cmd = reaper.GetExtState(REMOTE_KEY, "cmd")
  if not cmd or cmd == "" then return end
  local playing, paused = get_play_state()
  if cmd == "play_toggle" then
    if playing then
      if ad_hoc_region_idx then
        reaper.OnPauseButton()
      else
        local e = setlist.entries[current]
        if e and e.loop then next_song(true) else reaper.OnPauseButton() end
      end
    elseif paused then
      reaper.OnPauseButton()
    else
      play_entry(setlist.entries[current])
    end
  elseif cmd == "play" then
    if ad_hoc_region_idx then
      if paused then reaper.OnPauseButton() end
    else
      local e = setlist.entries[current]
      if playing and e and e.loop then next_song(true) else play_entry(e) end
    end
  elseif cmd == "next" then
    next_song()
  elseif cmd == "next_stop" then
    stop_play()
    next_song(false)
  elseif cmd == "prev" then
    prev_song()
  elseif cmd == "stop" then
    stop_play()
  elseif cmd == "refresh_regions" then
    scan_regions()
  elseif cmd == "fullscreen_toggle" then
    if mode == "SHOW" then V271.toggle_fullscreen() end
  else
    local n = cmd:match("^goto:(%d+)$")
    local region_id = cmd:match("^play_region:(%d+)$")
    if n then
      goto_i(tonumber(n), playing)
    elseif region_id then
      play_library_region(tonumber(region_id))
    end
  end
  reaper.DeleteExtState(REMOTE_KEY, "cmd", true)
end


-- ============================================================
-- SECTION 6 — THEME & FONTS (SAFE MODE)
-- ============================================================

local THEME_STYLE_COLOR_COUNT = 0
local function apply_theme()
  -- Apply the stock palette when available, then explicitly override the
  -- colors used by this UI. The explicit overrides keep the toggle reliable
  -- across ReaImGui versions and host themes.
  if theme == "Dark" then
    if reaper.ImGui_StyleColorsDark then pcall(reaper.ImGui_StyleColorsDark, ctx) end
  else
    if reaper.ImGui_StyleColorsLight then pcall(reaper.ImGui_StyleColorsLight, ctx) end
  end

  THEME_STYLE_COLOR_COUNT = 0
  if reaper.ImGui_PushStyleColor then
    local dark = {
      WindowBg=0x171B22FF, ChildBg=0x1D232CFF, PopupBg=0x202731FF,
      Text=0xE8ECF2FF, TextDisabled=0x8993A1FF, Border=0x3B4654FF,
      Separator=0x3B4654FF, MenuBarBg=0x222A35FF,
      FrameBg=0x29323EFF, FrameBgHovered=0x354252FF, FrameBgActive=0x405267FF,
      TitleBg=0x151A21FF, TitleBgActive=0x273342FF,
      Button=0x2D3948FF, ButtonHovered=0x3B4B60FF, ButtonActive=0x4A6685FF,
      Header=0x2B3B4EFF, HeaderHovered=0x3B536EFF, HeaderActive=0x46698FFF,
      TableHeaderBg=0x252E39FF, CheckMark=0x80B9FFFF,
      ScrollbarBg=0x151A21FF, ScrollbarGrab=0x465363FF,
      ScrollbarGrabHovered=0x5A6B80FF, ScrollbarGrabActive=0x7187A0FF,
      SliderGrab=0x6A9ED6FF, SliderGrabActive=0x8AB8EAFF,
      Tab=0x252F3BFF, TabHovered=0x3C526BFF, TabSelected=0x35485CFF
    }
    local light = {
      WindowBg=0xF1F3F6FF, ChildBg=0xE8EDF3FF, PopupBg=0xFFFFFFFF,
      Text=0x202630FF, TextDisabled=0x737E8CFF, Border=0xB6C0CCFF,
      Separator=0xB6C0CCFF, MenuBarBg=0xE6EBF1FF,
      FrameBg=0xDDE4ECFF, FrameBgHovered=0xCDD9E7FF, FrameBgActive=0xC1D0E1FF,
      TitleBg=0xDCE3EBFF, TitleBgActive=0xC9D5E3FF,
      Button=0xD9E2ECFF, ButtonHovered=0xC2D4E9FF, ButtonActive=0xAFC9E8FF,
      Header=0xD8E3EFFF, HeaderHovered=0xC2D8F0FF, HeaderActive=0xAFCBEAFF,
      TableHeaderBg=0xD1DAE5FF, CheckMark=0x236FC6FF,
      ScrollbarBg=0xE8EDF2FF, ScrollbarGrab=0xB5C0CDFF,
      ScrollbarGrabHovered=0x9AAABDFF, ScrollbarGrabActive=0x8095ADFF,
      SliderGrab=0x5A8CC4FF, SliderGrabActive=0x3674BAFF,
      Tab=0xD4DDE7FF, TabHovered=0xBED3E9FF, TabSelected=0xFFFFFFFF
    }
    local palette = (theme == "Light") and light or dark
    for name, color in pairs(palette) do
      local getter = reaper["ImGui_Col_" .. name]
      if getter then
        local ok_idx, idx = pcall(getter)
        if ok_idx and idx ~= nil then
          local ok_push = pcall(reaper.ImGui_PushStyleColor, ctx, idx, color)
          if ok_push then THEME_STYLE_COLOR_COUNT = THEME_STYLE_COLOR_COUNT + 1 end
        end
      end
    end
  end

  if reaper.ImGui_SetNextWindowBgAlpha then
    reaper.ImGui_SetNextWindowBgAlpha(ctx, 1.0)
  end
end
local function pop_theme()
  if THEME_STYLE_COLOR_COUNT > 0 and reaper.ImGui_PopStyleColor then
    pcall(reaper.ImGui_PopStyleColor, ctx, THEME_STYLE_COLOR_COUNT)
  end
  THEME_STYLE_COLOR_COUNT = 0
end

local function rebuild_fonts()
  if not USE_ONLY_DEFAULT_FONT then
    local sz_ui   = math.max(12, math.floor(16 * UI_SCALE))
    local sz_big  = math.max(16, math.floor(23 * UI_SCALE))
    local sz_huge = math.max(28, math.floor(42 * UI_SCALE))
    FONT_UI   = reaper.ImGui_CreateFont("sans-serif", sz_ui)
    FONT_BIG  = reaper.ImGui_CreateFont("sans-serif", sz_big)
    FONT_HUGE = reaper.ImGui_CreateFont("sans-serif", sz_huge)
    if FONT_UI   then reaper.ImGui_Attach(ctx, FONT_UI)   end
    if FONT_BIG  then reaper.ImGui_Attach(ctx, FONT_BIG)  end
    if FONT_HUGE then reaper.ImGui_Attach(ctx, FONT_HUGE) end
  end
  pcall(reaper.ImGui_BuildFontAtlas, ctx)
end
local function push_song_font()
  if FONT_BIG and reaper.ImGui_PushFont then reaper.ImGui_PushFont(ctx, FONT_BIG, math.max(16, math.floor(23 * UI_SCALE))) end
end
local function pop_song_font()
  if FONT_BIG and reaper.ImGui_PopFont then reaper.ImGui_PopFont(ctx) end
end

-- Keep the active UI scale in sync with the selected interface mode.
-- Fonts are rebuilt only when the mode changes the effective scale.
local function sync_mode_ui_scale()
  local wanted = (mode == "SHOW") and UI_SCALE_SHOW or UI_SCALE_EDIT
  if math.abs((UI_SCALE or 1.20) - wanted) > 1e-3 then
    UI_SCALE = wanted
    rebuild_fonts()
  end
end


V271.SIZE_PRESETS = {
  SMALL = {w=850, h=560, scale=0.90},
  MEDIUM = {w=1024, h=680, scale=1.00},
  BIG = {w=1280, h=820, scale=1.20}
}
V271.apply_size_preset = function(name)
  local preset = V271.SIZE_PRESETS[name]
  if not preset then return end
  V271.size_preset = name
  fullscreen = false
  V271.window_w, V271.window_h = preset.w, preset.h
  UI_SCALE_EDIT, UI_SCALE_SHOW = preset.scale, preset.scale
  UI_SCALE = (mode == "SHOW") and UI_SCALE_SHOW or UI_SCALE_EDIT
  rebuild_fonts()
  V271.window_resize_pending = true
  mark_settings_dirty()
  save_settings(true)
end

V271.set_fullscreen = function(enabled)
  enabled = enabled and true or false
  if enabled == fullscreen then return end
  if enabled then
    if reaper.ImGui_GetWindowSize then
      local w, h = reaper.ImGui_GetWindowSize(ctx)
      if w and h and w > 300 and h > 250 then
        V271.window_w, V271.window_h = math.floor(w + 0.5), math.floor(h + 0.5)
      end
    end
    fullscreen = true
  else
    fullscreen = false
    V271.window_resize_pending = true
  end
  mark_settings_dirty()
  save_settings(true)
end
V271.toggle_fullscreen = function()
  V271.set_fullscreen(not fullscreen)
end

V271.shell_quote = function(value)
  value = tostring(value or "")
  if is_windows() then return '"' .. value:gsub('"', '""') .. '"' end
  return "'" .. value:gsub("'", "'\''") .. "'"
end

V271.read_command_line = function(command)
  local stderr_redirect = is_windows() and " 2>NUL" or " 2>/dev/null"
  local pipe = io.popen(command .. stderr_redirect, "r")
  if not pipe then return nil end
  local value = pipe:read("*a") or ""
  pipe:close()
  value = value:match("^%s*(.-)%s*$") or ""
  return value ~= "" and value or nil
end
V271.normalize_web_url = function(value)
  value = tostring(value or ""):match("^%s*(.-)%s*$") or ""
  if value == "" or value:find("%s") then return nil end
  if not value:match("^https?://[^/]+") then return nil end
  local host = value:match("^https?://([^/]+)") or ""
  if host == "" or host:find("[^%w%.:%-%[%]]") then return nil end
  return value
end

V271.copy_to_clipboard = function(value)
  if reaper.CF_SetClipboard then
    local ok = pcall(reaper.CF_SetClipboard, value)
    if ok then return true end
  end
  local osname = reaper.GetOS and reaper.GetOS() or ""
  local command
  if osname:find("OSX") or osname:find("macOS") then command = "pbcopy"
  elseif osname:find("Win") then command = "clip"
  else command = "xclip -selection clipboard" end
  local pipe = io.popen(command, "w")
  if not pipe then return false end
  pipe:write(value)
  pipe:close()
  return true
end

V271.open_url_in_browser = function(url)
  if reaper.CF_ShellExecute then
    local ok = pcall(reaper.CF_ShellExecute, url)
    if ok then return true end
  end
  if reaper.ExecProcess then
    local osname = reaper.GetOS and reaper.GetOS() or ""
    local cmd = osname:find("Win") and ("cmd /c start \"\" " .. V271.shell_quote(url)) or ("open " .. V271.shell_quote(url))
    local ok = pcall(reaper.ExecProcess, cmd, 0)
    if ok then return true end
  end
  return false
end

V271.web_interface_button = function()
  if reaper.ImGui_Button(ctx, "WEB##toolbar_web") then
    local url = V271.normalize_web_url(V271.WEB_URL)
    if not url then
      reaper.MB(L("Set a valid WEB URL in Settings → WEB Browser Interface first."), APP, 0)
    else
      V271.copy_to_clipboard(url)
      V271.open_url_in_browser(url)
    end
  end
end


V271.poll_window_geometry = function(force)
  if fullscreen or V271.window_resize_pending or startup_resize_pending or not reaper.ImGui_GetWindowSize then return end
  local t = now()
  if not force and t - V271.last_geometry_poll < 0.75 then return end
  V271.last_geometry_poll = t
  local w, h = reaper.ImGui_GetWindowSize(ctx)
  if w and h and w > 300 and h > 250 then
    if math.abs(w - V271.window_w) > 3 or math.abs(h - V271.window_h) > 3 then
      V271.window_w, V271.window_h = math.floor(w + 0.5), math.floor(h + 0.5)
      V271.size_preset = "CUSTOM"
      mark_settings_dirty()
    end
  end
end


-- ============================================================
-- SECTION 7 — GUI: TOOLBAR, EDIT-PANEL, SHOW-PANEL
-- ============================================================

local function truncate_ui_text(value, max_width)
  value = tostring(value or "")
  if not reaper.ImGui_CalcTextSize then return value end
  local w = reaper.ImGui_CalcTextSize(ctx, value)
  if w <= max_width then return value end
  local ellipsis = "…"
  local chars = {}
  if utf8 and utf8.codes then
    for _, code in utf8.codes(value) do chars[#chars+1] = utf8.char(code) end
  else
    for i=1,#value do chars[#chars+1] = value:sub(i,i) end
  end
  while #chars > 1 do
    table.remove(chars)
    local candidate = table.concat(chars) .. ellipsis
    local cw = reaper.ImGui_CalcTextSize(ctx, candidate)
    if cw <= max_width then return candidate end
  end
  return ellipsis
end

local function draw_size_preset_button(width, height)
  if reaper.ImGui_Button(ctx, "SIZE##toolbar_size", width, height) then
    reaper.ImGui_OpenPopup(ctx, "Setlist Size Presets")
  end
  if reaper.ImGui_BeginPopup(ctx, "Setlist Size Presets") then
    for _, name in ipairs({"SMALL", "MEDIUM", "BIG"}) do
      if reaper.ImGui_MenuItem(ctx, L(name:sub(1,1)..name:sub(2):lower())) then V271.apply_size_preset(name) end
    end
    reaper.ImGui_EndPopup(ctx)
  end
end

local function toolbar()
  local playing_region = get_playing_setlist_region()
  local selected_region = get_selected_setlist_region()
  local clock_region = playing_region or selected_region
  local clock_is_playing = (playing_region ~= nil)
  local toolbar_height = clock_region and math.floor((clock_is_playing and 286 or 226) * UI_SCALE) or math.floor(52 * UI_SCALE)

  local toolbar_visible = reaper.ImGui_BeginChild(ctx, "toolbar", 0, toolbar_height, 0)
  if toolbar_visible then
    -- Left cluster: mode, Lua theme and fullscreen.
    if reaper.ImGui_Button(ctx, (mode=="EDIT" and "● " or "○ ")..L("Edit").." (E)") then mode="EDIT" end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, (mode=="SHOW" and "● " or "○ ")..L("Show").." (H)") then mode="SHOW" end
    reaper.ImGui_SameLine(ctx, 0, math.floor(10*UI_SCALE))
    if reaper.ImGui_Button(ctx, (theme=="Dark" and "🌙 "..L("Dark") or "🌞 "..L("Light"))) then
      theme = (theme=="Dark") and "Light" or "Dark"
      mark_settings_dirty(); save_settings(true)
    end
    reaper.ImGui_SameLine(ctx, 0, math.floor(10*UI_SCALE))
    local fs_disabled = (mode ~= "SHOW")
    if fs_disabled and reaper.ImGui_BeginDisabled then reaper.ImGui_BeginDisabled(ctx, true) end
    if reaper.ImGui_Button(ctx, fullscreen and "⤢ "..L("Windowed") or "⤢ "..L("Fullscreen").." (F)") then
      V271.toggle_fullscreen()
    end
    if fs_disabled and reaper.ImGui_EndDisabled then reaper.ImGui_EndDisabled(ctx) end

    -- Right cluster: SIZE and WEB. Keep the toolbar on one line.
    if reaper.ImGui_GetContentRegionAvail and reaper.ImGui_GetCursorPosX and reaper.ImGui_SetCursorPosX then
      local avail_w = select(1, reaper.ImGui_GetContentRegionAvail(ctx)) or 0
      local cursor_x = reaper.ImGui_GetCursorPosX(ctx) or 0
      local right_cluster_w = math.floor((76 + 62 + 12) * UI_SCALE)
      if avail_w > right_cluster_w then
        reaper.ImGui_SameLine(ctx, 0, 0)
        reaper.ImGui_SetCursorPosX(ctx, cursor_x + avail_w - right_cluster_w)
        local bw, bh = math.floor(76*UI_SCALE), math.floor(27*UI_SCALE)
        draw_size_preset_button(bw, bh)
        reaper.ImGui_SameLine(ctx, 0, math.floor(8*UI_SCALE))
        V271.web_interface_button()
      else
        reaper.ImGui_SameLine(ctx)
        draw_size_preset_button(math.floor(76*UI_SCALE), math.floor(27*UI_SCALE))
        reaper.ImGui_SameLine(ctx); V271.web_interface_button()
      end
    else
      reaper.ImGui_SameLine(ctx); V271.web_interface_button()
    end

    -- Transport stays in a single horizontal row below the toolbar controls.
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, mode == "SHOW" and "⏮ "..L("Prev").." (↑/←)" or "⏮ "..L("Prev").." (P)") then prev_song() end
    local play_btn_label = "▶ "..L("Play").." (Space)"
    local playing, paused = get_play_state()
    if playing then
      local e = setlist.entries[current]
      if not ad_hoc_region_idx and e and e.loop then play_btn_label = "⏭ "..L("Skip Loop").." (Space)"
      else play_btn_label = "⏸ "..L("Pause").." (Space)" end
    elseif paused then play_btn_label = "▶ "..L("Resume").." (Space)" end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, play_btn_label) then
      local e = setlist.entries[current]
      if playing then
        if not ad_hoc_region_idx and e and e.loop then next_song(true) else reaper.OnPauseButton() end
      elseif paused then reaper.OnPauseButton()
      else play_selected_setlist_song() end
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, "⏹ "..L("Stop")) then stop_play() end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, mode == "SHOW" and "⏭ "..L("Next").." (↓/→)" or "⏭ "..L("Next").." (N)") then next_song() end

    if clock_region then
      local clock_pos = clock_is_playing and ((reaper.GetPlayPosition and reaper.GetPlayPosition()) or clock_region.start or 0)
        or ((reaper.GetCursorPosition and reaper.GetCursorPosition()) or clock_region.start or 0)
      local elapsed = 0
      if clock_pos >= (clock_region.start or 0) and clock_pos <= (clock_region.fin or 0) then
        elapsed = math.max(0, clock_pos - (clock_region.start or 0))
      end
      if clock_is_playing then elapsed = math.max(0, math.min(region_duration_sec(clock_region), elapsed)) end

      reaper.ImGui_Separator(ctx)
      reaper.ImGui_Text(ctx, clock_is_playing and L("NOW PLAYING") or L("SELECTED REGION"))
      local avail_w = (reaper.ImGui_GetContentRegionAvail and select(1, reaper.ImGui_GetContentRegionAvail(ctx))) or 600
      local name = clock_region.name or L("Unnamed Region")
      if FONT_BIG and reaper.ImGui_PushFont then reaper.ImGui_PushFont(ctx, FONT_BIG, math.max(18, math.floor(27*UI_SCALE))) end
      reaper.ImGui_Text(ctx, truncate_ui_text(name, math.max(120, avail_w - 8)))
      if FONT_BIG and reaper.ImGui_PopFont then reaper.ImGui_PopFont(ctx) end

      if FONT_HUGE and reaper.ImGui_PushFont then reaper.ImGui_PushFont(ctx, FONT_HUGE, math.max(32, math.floor(46*UI_SCALE))) end
      reaper.ImGui_Text(ctx, format_region_clock(elapsed))
      if FONT_HUGE and reaper.ImGui_PopFont then reaper.ImGui_PopFont(ctx) end

      if clock_is_playing then
        local remaining_sec, looping = get_setlist_remaining_estimate()
        reaper.ImGui_Separator(ctx)
        reaper.ImGui_Text(ctx, L("ESTIMATED SET END"))
        if ad_hoc_region_idx and playing_region and playing_region.idx == ad_hoc_region_idx then
          reaper.ImGui_Text(ctx, L("LIBRARY TRACK · ETA UNAVAILABLE"))
        elseif looping then
          reaper.ImGui_Text(ctx, L("LOOP ACTIVE · NO FIXED END TIME"))
        elseif remaining_sec ~= nil then
          local eta = os.time() + math.floor(math.max(0, remaining_sec) + 0.5)
          reaper.ImGui_Text(ctx, os.date("%H:%M", eta))
        else
          reaper.ImGui_Text(ctx, "—")
        end
      end
      if clock_is_playing and selected_region and selected_region.idx ~= playing_region.idx then
        local selected_text = L("SELECTED: ") .. (selected_region.name or L("Unnamed Region"))
        reaper.ImGui_Text(ctx, truncate_ui_text(selected_text, math.max(120, avail_w - 8)))
      end
    end
    reaper.ImGui_EndChild(ctx)
  end
end

-- SHOW-Mode: read-only (Buttons/Checkboxen disabled)
local function begin_disabled_if_show()
  if mode=="SHOW" and reaper.ImGui_BeginDisabled then
    reaper.ImGui_BeginDisabled(ctx, true)
    return true
  end
  return false
end
local function end_disabled_if_show(active)
  if active and reaper.ImGui_EndDisabled then
    reaper.ImGui_EndDisabled(ctx)
  end
end

local function panel_edit()
  local avail_w = (reaper.ImGui_GetContentRegionAvail and select(1, reaper.ImGui_GetContentRegionAvail(ctx))) or 0
  local left_w  = math.floor(avail_w * 0.50)

  local regions_visible = reaper.ImGui_BeginChild(ctx, "regions", left_w, 0, 0)
  if regions_visible then
    reaper.ImGui_Text(ctx, L("Regions"))
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Force Refresh")) then
      scan_regions()
      V271.regions_dirty = false
      if V271.active_project and reaper.GetProjectStateChangeCount then
        V271.last_project_state_count = reaper.GetProjectStateChangeCount(V271.active_project)
      end
      region_selection_anchor = nil
      for idx in pairs(selected_region_indices) do
        local found = false
        for _, rr in ipairs(regions) do if rr.idx == idx then found = true; break end end
        if not found then selected_region_indices[idx] = nil end
      end
    end

    local selected_regions = selected_region_list()
    if #selected_regions > 0 then
      reaper.ImGui_Text(ctx, L("Selected:") .. " " .. tostring(#selected_regions))
      if #selected_regions > 1 then
        reaper.ImGui_SameLine(ctx)
        reaper.ImGui_Text(ctx, L("Bulk color:"))
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_SetNextItemWidth then reaper.ImGui_SetNextItemWidth(ctx, math.floor(34*UI_SCALE)) end
        draw_selected_regions_color_picker(selected_regions)
      end
      reaper.ImGui_SameLine(ctx)
      if reaper.ImGui_Button(ctx, L("Add Selected") .. " ("..tostring(#selected_regions)..")") then
        for _, rr in ipairs(selected_regions) do
          setlist.entries[#setlist.entries+1] = { region_idx = rr.idx, continue = false, name = rr.name, loop = false }
        end
        if #selected_regions > 0 then current = #setlist.entries end
      end
      reaper.ImGui_SameLine(ctx)
      if reaper.ImGui_Button(ctx, L("Clear")) then clear_region_selection() end
    end
    reaper.ImGui_TextDisabled(ctx, L("Click to select  |  CMD-click: add/remove  |  SHIFT-click: range"))
    reaper.ImGui_Separator(ctx)

    -- Keep the region list in its own scrollable child so the heading,
    -- Reload and bulk-selection controls stay pinned above it.
    local regions_list_visible = reaper.ImGui_BeginChild(ctx, "regions_list_scroll", 0, 0, 0)
    if regions_list_visible then
    if reaper.ImGui_BeginTable(ctx, "tbl_regions", 5,
        reaper.ImGui_TableFlags_RowBg() | reaper.ImGui_TableFlags_Resizable()) then
      reaper.ImGui_TableSetupColumn(ctx, L("Idx"),  reaper.ImGui_TableColumnFlags_WidthFixed(), 40)
      reaper.ImGui_TableSetupColumn(ctx, L("Name"))
      reaper.ImGui_TableSetupColumn(ctx, L("Color"), reaper.ImGui_TableColumnFlags_WidthFixed(), 54)
      reaper.ImGui_TableSetupColumn(ctx, L("Len (min)"), reaper.ImGui_TableColumnFlags_WidthFixed(), 90)
      reaper.ImGui_TableSetupColumn(ctx, "",     reaper.ImGui_TableColumnFlags_WidthFixed(), 80)
      reaper.ImGui_TableHeadersRow(ctx)

      for i, r in ipairs(regions) do
        local dur_min = region_duration_sec(r) / 60.0
        local region_selected = selected_region_indices[r.idx] == true
        reaper.ImGui_TableNextRow(ctx)
        set_region_selection_row_background(region_selected)
        reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, tostring(r.idx))
        reaper.ImGui_TableNextColumn(ctx)
        push_song_font()
        local select_label = (region_selected and "✓ " or "") .. (r.name or "") .. "##region_select_" .. tostring(r.idx)
        local clicked = reaper.ImGui_Selectable(ctx, select_label, region_selected)
        pop_song_font()
        if clicked then select_region_from_click(i, r.idx) end
        reaper.ImGui_TableNextColumn(ctx); draw_region_color_picker(r, "_edit")
        reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, string.format("%.1f", dur_min))
        reaper.ImGui_TableNextColumn(ctx)
        if reaper.ImGui_Button(ctx, L("Add").."##"..i) then
          setlist.entries[#setlist.entries+1] = { region_idx = r.idx, continue = false, name = r.name, loop = false }
          current = #setlist.entries
        end
      end
      reaper.ImGui_EndTable(ctx)
    end
    reaper.ImGui_EndChild(ctx)
    end
    reaper.ImGui_EndChild(ctx)
  end

  reaper.ImGui_SameLine(ctx, 0, math.floor(10*UI_SCALE))

  local setlist_visible = reaper.ImGui_BeginChild(ctx, "setlist", 0, 0, 0)
  if setlist_visible then
    reaper.ImGui_Text(ctx, L("Setlist"))
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, "+ "..L("SECTION")) then
      table.insert(setlist.entries, {type="divider", title="SECTION", subtitle="", color=0x404040FF, color_rgba=true, duration_sec=0})
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Save")) then save_set() end
    reaper.ImGui_SameLine(ctx)

    if reaper.ImGui_BeginCombo(ctx, L("Load"), files[selected_set_file] or "(none)") then
      for i, fn in ipairs(files) do
        local sel = (i == selected_set_file)
        if reaper.ImGui_Selectable(ctx, fn, sel) then
          selected_set_file = i
          load_set_by_index(i)
        end
      end
      reaper.ImGui_EndCombo(ctx)
    end

    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Delete")) and files[selected_set_file] then
      local ret = reaper.MB(L("Delete ")..files[selected_set_file].." ?", L("Delete"), 4)
      if ret == 6 then delete_set_by_index(selected_set_file) end
    end

    reaper.ImGui_SameLine(ctx)
    reaper.ImGui_Text(ctx, " "..L("Name")..":")
    local changed, nm = reaper.ImGui_InputText(ctx, "##setname", setlist.name or "", 256)
    if changed then setlist.name = nm end

    local total_min = setlist_total_minutes()
    reaper.ImGui_SameLine(ctx, 0, math.floor(16*UI_SCALE))
    reaper.ImGui_Text(ctx, string.format("%s %.1f min", L("Total set time:"), total_min))

    reaper.ImGui_Separator(ctx)

    if reaper.ImGui_BeginTable(ctx, "tbl_setlist", 7,
        reaper.ImGui_TableFlags_RowBg() | reaper.ImGui_TableFlags_Resizable()) then
      reaper.ImGui_TableSetupColumn(ctx, "#",     reaper.ImGui_TableColumnFlags_WidthFixed(), 42)
      reaper.ImGui_TableSetupColumn(ctx, L("Song"))
      reaper.ImGui_TableSetupColumn(ctx, L("Continue"), reaper.ImGui_TableColumnFlags_WidthFixed(), 90)
      reaper.ImGui_TableSetupColumn(ctx, L("Loop"),     reaper.ImGui_TableColumnFlags_WidthFixed(), 60)
      reaper.ImGui_TableSetupColumn(ctx, L("Up"),       reaper.ImGui_TableColumnFlags_WidthFixed(), 40)
      reaper.ImGui_TableSetupColumn(ctx, L("Down"),     reaper.ImGui_TableColumnFlags_WidthFixed(), 50)
      reaper.ImGui_TableSetupColumn(ctx, L("Del"),      reaper.ImGui_TableColumnFlags_WidthFixed(), 40)
      reaper.ImGui_TableHeadersRow(ctx)

      for i, e in ipairs(setlist.entries) do
        reaper.ImGui_TableNextRow(ctx)
        if is_divider(e) then
          set_divider_row_background(e)
          local text_pushed = push_divider_text_color(e)
          reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, "—")
          reaper.ImGui_TableNextColumn(ctx)
          push_song_font()
          local avail_w = (reaper.ImGui_GetContentRegionAvail and select(1, reaper.ImGui_GetContentRegionAvail(ctx))) or 300
          local gap = math.floor(6*UI_SCALE)
          local duration_w = math.max(90, math.floor(104*UI_SCALE))
          local title_w = math.max(78, math.floor(avail_w * 0.34))
          if reaper.ImGui_SetNextItemWidth then reaper.ImGui_SetNextItemWidth(ctx, title_w) end
          local ch, title = reaper.ImGui_InputText(ctx, "##section_title"..i, e.title or "SECTION", 256)
          if ch then e.title = title end
          reaper.ImGui_SameLine(ctx, 0, gap)
          local subtitle_w = math.max(55, avail_w - title_w - math.floor(48*UI_SCALE) - gap*2)
          if reaper.ImGui_SetNextItemWidth then reaper.ImGui_SetNextItemWidth(ctx, subtitle_w) end
          local ch2, subtitle = reaper.ImGui_InputText(ctx, "##section_subtitle"..i, e.subtitle or "", 256)
          if ch2 then e.subtitle = subtitle end
          reaper.ImGui_SameLine(ctx, 0, gap)
          if reaper.ImGui_SetNextItemWidth then reaper.ImGui_SetNextItemWidth(ctx, math.floor(26*UI_SCALE)) end
          draw_divider_color_picker(e)

          -- Duration is placed on its own line so it remains usable at large UI scales.
          reaper.ImGui_Text(ctx, L("Duration (HH:MM:SS)"))
          reaper.ImGui_SameLine(ctx, 0, gap)
          if SECTION_DURATION_BUFFER[e] == nil then
            SECTION_DURATION_BUFFER[e] = format_section_duration(e.duration_sec)
          end
          if reaper.ImGui_SetNextItemWidth then reaper.ImGui_SetNextItemWidth(ctx, duration_w) end
          local duration_changed, duration_text = reaper.ImGui_InputText(ctx, "##section_duration"..i, SECTION_DURATION_BUFFER[e], 32)
          if duration_changed then
            SECTION_DURATION_BUFFER[e] = duration_text
            local parsed_duration = parse_section_duration(duration_text)
            if parsed_duration ~= nil then e.duration_sec = parsed_duration end
          end
          pop_song_font()
          reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, L("SECTION"))
          reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, format_section_duration(e.duration_sec))
          pop_divider_text_color(text_pushed)
        else
          local r = R(e.region_idx) or R_by_name(e.name)
          if r and not e.name then e.name = r.name end
          setlist_row_background(r, i == current)
          local row_text_pushed = push_region_row_text_color(r, i == current)
          reaper.ImGui_TableNextColumn(ctx)
          local row_label = (i == current and "▶ " or "") .. string.format("%02d", song_number(i))
          if reaper.ImGui_Selectable(ctx, row_label, i == current) then current = i end
          reaper.ImGui_TableNextColumn(ctx)
          push_song_font(); reaper.ImGui_Text(ctx, (r and r.name) or (e.name or "<missing>")); pop_song_font()
          pop_divider_text_color(row_text_pushed)
          reaper.ImGui_TableNextColumn(ctx)
          local cont = (e.continue ~= false)
          local _, new = reaper.ImGui_Checkbox(ctx, "##cont"..i, cont)
          if new ~= cont then e.continue = new end
          reaper.ImGui_TableNextColumn(ctx)
          local lp = (e.loop == true)
          local _, new_lp = reaper.ImGui_Checkbox(ctx, "##loop"..i, lp)
          if new_lp ~= lp then e.loop = new_lp end
        end
        -- Keep row management controls available for both songs and dividers.
        reaper.ImGui_TableNextColumn(ctx)
        if reaper.ImGui_Button(ctx, "▲##"..i) and i > 1 then
          setlist.entries[i], setlist.entries[i-1] = setlist.entries[i-1], setlist.entries[i]
          if current == i then current = i-1 elseif current == i-1 then current = i end
        end
        reaper.ImGui_TableNextColumn(ctx)
        if reaper.ImGui_Button(ctx, "▼##"..i) and i < #setlist.entries then
          setlist.entries[i], setlist.entries[i+1] = setlist.entries[i+1], setlist.entries[i]
          if current == i then current = i+1 elseif current == i+1 then current = i end
        end
        reaper.ImGui_TableNextColumn(ctx)
        if reaper.ImGui_Button(ctx, "X##"..i) then
          table.remove(setlist.entries, i)
          if current >= i then current = math.max(1, current - 1) end
          local next_song_row = find_song_index(current, 1) or find_song_index(current, -1)
          current = next_song_row or 1
        end
      end
      reaper.ImGui_EndTable(ctx)
    end

    reaper.ImGui_EndChild(ctx)
  end
end

local function panel_show()
  reaper.ImGui_Text(ctx, L("Setlist:").." "..(setlist.name or ""))
  reaper.ImGui_Separator(ctx)
  if not HAS_JS_VKEYS then
    reaper.ImGui_TextDisabled(ctx, L("SHOW keyboard requires js_ReaScriptAPI"))
  end

  -- Transport is pinned in the shared toolbar above; SHOW panel starts with the setlist table.
  reaper.ImGui_Separator(ctx)

  if reaper.ImGui_BeginTable(ctx, "tbl_showlist", 7,
      reaper.ImGui_TableFlags_RowBg() | reaper.ImGui_TableFlags_Resizable()) then
    reaper.ImGui_TableSetupColumn(ctx, "#",     reaper.ImGui_TableColumnFlags_WidthFixed(), 42)
    reaper.ImGui_TableSetupColumn(ctx, L("Song"))
    reaper.ImGui_TableSetupColumn(ctx, L("Continue"), reaper.ImGui_TableColumnFlags_WidthFixed(), 90)
    reaper.ImGui_TableSetupColumn(ctx, L("Loop"),     reaper.ImGui_TableColumnFlags_WidthFixed(), 60)
    reaper.ImGui_TableSetupColumn(ctx, L("Up"),       reaper.ImGui_TableColumnFlags_WidthFixed(), 40)
    reaper.ImGui_TableSetupColumn(ctx, L("Down"),     reaper.ImGui_TableColumnFlags_WidthFixed(), 50)
    reaper.ImGui_TableSetupColumn(ctx, L("Del"),      reaper.ImGui_TableColumnFlags_WidthFixed(), 40)
    reaper.ImGui_TableHeadersRow(ctx)

    for i, e in ipairs(setlist.entries) do
      reaper.ImGui_TableNextRow(ctx)
      if is_divider(e) then
        set_divider_row_background(e)
        local text_pushed = push_divider_text_color(e)
        reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, "—")
        reaper.ImGui_TableNextColumn(ctx)
        push_song_font()
        reaper.ImGui_Text(ctx, (e.title or "SECTION") .. ((e.subtitle and e.subtitle ~= "") and ("  ·  " .. e.subtitle) or ""))
        pop_song_font()
        reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, L("SECTION"))
        reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, format_section_duration(e.duration_sec))
        pop_divider_text_color(text_pushed)
      else
        local r = R(e.region_idx) or R_by_name(e.name)
        if r and not e.name then e.name = r.name end
        setlist_row_background(r, i == current)
        local row_text_pushed = push_region_row_text_color(r, i == current)
        reaper.ImGui_TableNextColumn(ctx)
        local row_label = (i == current and "▶ " or "") .. string.format("%02d", song_number(i))
        if reaper.ImGui_Selectable(ctx, row_label, i == current) then current = i end
        reaper.ImGui_TableNextColumn(ctx)
        push_song_font(); reaper.ImGui_Text(ctx, (r and r.name) or (e.name or "<missing>")); pop_song_font()
        pop_divider_text_color(row_text_pushed)
        local dis = begin_disabled_if_show()
        reaper.ImGui_TableNextColumn(ctx)
        local cont = (e.continue ~= false)
        local _, new = reaper.ImGui_Checkbox(ctx, "##cont_show"..i, cont)
        if new ~= cont then e.continue = new end
        reaper.ImGui_TableNextColumn(ctx)
        local lp = (e.loop == true)
        local _, new_lp = reaper.ImGui_Checkbox(ctx, "##loop_show"..i, lp)
        if new_lp ~= lp then e.loop = new_lp end
        end_disabled_if_show(dis)
      end
      -- Read-only placeholders preserve the table's column structure in SHOW mode.
      reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, "")
      reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, "")
      reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, "")
    end
    reaper.ImGui_EndTable(ctx)
  end

  reaper.ImGui_Separator(ctx)
  if reaper.ImGui_Button(ctx, (show_project_library and "▼ "..L("Hide library") or "▶ "..L("Show library"))) then
    show_project_library = not show_project_library
    if show_project_library then scan_regions() end
  end
  if show_project_library then
    reaper.ImGui_Text(ctx, L("Regions not in setlist"))
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Reload")) then scan_regions() end
    local changed_filter, new_filter = reaper.ImGui_InputText(ctx, L("Search regions...").."##project_library_filter", project_library_filter, 256)
    if changed_filter then project_library_filter = new_filter end
    if reaper.ImGui_BeginTable(ctx, "tbl_show_project_library", 3, reaper.ImGui_TableFlags_RowBg() | reaper.ImGui_TableFlags_Resizable()) then
      -- Put the compact PLAY action at the far left of every library row.
      -- The previous rightmost, oversized column caused translated labels to clip
      -- and made the action appear detached from its region.
      local lib_play_col_w = math.floor(88 * UI_SCALE)
      local lib_len_col_w = math.floor(82 * UI_SCALE)
      reaper.ImGui_TableSetupColumn(ctx, L("Play"), reaper.ImGui_TableColumnFlags_WidthFixed(), lib_play_col_w)
      reaper.ImGui_TableSetupColumn(ctx, L("Name"))
      reaper.ImGui_TableSetupColumn(ctx, L("Len (min)"), reaper.ImGui_TableColumnFlags_WidthFixed(), lib_len_col_w)
      reaper.ImGui_TableHeadersRow(ctx)
      local match_count = 0
      local available_library_regions = project_library_regions()
      for _, rr in ipairs(available_library_regions) do
        if project_library_filter == "" or (rr.name or ""):lower():find(project_library_filter:lower(), 1, true) then
          match_count = match_count + 1
          reaper.ImGui_TableNextRow(ctx)
          reaper.ImGui_TableNextColumn(ctx)
          local lib_button_w = math.max(58, lib_play_col_w - math.floor(10 * UI_SCALE))
          if reaper.ImGui_Button(ctx, L("Play").."##lib"..tostring(rr.idx), lib_button_w, math.floor(34*UI_SCALE)) then
            play_library_region(rr.idx)
          end
          reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, rr.name or ("Region "..tostring(rr.idx)))
          reaper.ImGui_TableNextColumn(ctx); reaper.ImGui_Text(ctx, string.format("%.1f", region_duration_sec(rr)/60))
        end
      end
      reaper.ImGui_EndTable(ctx)
      if match_count == 0 then
        local empty_key = (#regions == 0) and "No regions in project"
          or ((#available_library_regions == 0) and "All regions already in setlist" or "No matching regions")
        reaper.ImGui_TextDisabled(ctx, L(empty_key))
      end
    end
  end
end


-- ============================================================
-- SECTION 8 — HILFE- & INFO-POPUPS
-- ============================================================

local function draw_help_popups()
  if show_warning_pending then
    local w,h = display_size()
    reaper.ImGui_SetNextWindowPos(ctx, w*0.5, h*0.5, reaper.ImGui_Cond_Appearing(), 0.5, 0.5)
    reaper.ImGui_SetNextWindowSize(ctx, math.floor(560*UI_SCALE), 0, reaper.ImGui_Cond_Appearing())
    reaper.ImGui_OpenPopup(ctx, L("Live Show Warning"))
    V271.warning_popup_open = true
    show_warning_pending = false
  end
  if reaper.ImGui_BeginPopupModal(ctx, L("Live Show Warning"), true) then
    reaper.ImGui_TextWrapped(ctx, L("Disclaimer:\n\nThis script is provided without warranty. Use in live situations is entirely at your own risk. Test thoroughly before using it in a live show."))
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, "OK") then
      reaper.ImGui_CloseCurrentPopup(ctx)
      V271.warning_popup_open = false
    end
    reaper.ImGui_EndPopup(ctx)
  end

  if show_help_quick then
    local w,h = display_size()
    reaper.ImGui_SetNextWindowPos(ctx, w*0.5, h*0.5, reaper.ImGui_Cond_Appearing(), 0.5, 0.5)
    reaper.ImGui_SetNextWindowSize(ctx, math.floor(560*UI_SCALE), 0, reaper.ImGui_Cond_Appearing())
    reaper.ImGui_OpenPopup(ctx, L("Quick Start"))
    show_help_quick = false
  end
  if reaper.ImGui_BeginPopupModal(ctx, L("Quick Start"), true) then
    reaper.ImGui_TextWrapped(ctx, L("1. Choose a setlist folder (Settings -> Setlist folder)\n2. Create regions in REAPER; the list updates automatically (use Force Refresh if needed)\n3. Add regions to the setlist and Save\n4. Switch to SHOW mode for performance operation"))
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, "OK##quick") then reaper.ImGui_CloseCurrentPopup(ctx) end
    reaper.ImGui_EndPopup(ctx)
  end

  if show_help_keys then
    local w,h = display_size()
    reaper.ImGui_SetNextWindowPos(ctx, w*0.5, h*0.5, reaper.ImGui_Cond_Appearing(), 0.5, 0.5)
    reaper.ImGui_SetNextWindowSize(ctx, math.floor(560*UI_SCALE), 0, reaper.ImGui_Cond_Appearing())
    reaper.ImGui_OpenPopup(ctx, L("Shortcuts"))
    show_help_keys = false
  end
  if reaper.ImGui_BeginPopupModal(ctx, L("Shortcuts"), true) then
    reaper.ImGui_TextWrapped(ctx, L("Space: Play/Pause (skip current loop when Loop is enabled)\nN: Next song\nP: Previous song\nE: EDIT mode\nH: SHOW mode\nF: Fullscreen (SHOW mode only)"))
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, "OK##keys") then reaper.ImGui_CloseCurrentPopup(ctx) end
    reaper.ImGui_EndPopup(ctx)
  end

  if show_help_about then
    local w,h = display_size()
    reaper.ImGui_SetNextWindowPos(ctx, w*0.5, h*0.5, reaper.ImGui_Cond_Appearing(), 0.5, 0.5)
    reaper.ImGui_SetNextWindowSize(ctx, math.floor(560*UI_SCALE), 0, reaper.ImGui_Cond_Appearing())
    reaper.ImGui_OpenPopup(ctx, L("About & Support"))
    show_help_about = false
  end
  if reaper.ImGui_BeginPopupModal(ctx, L("About & Support"), true) then
    reaper.ImGui_TextWrapped(ctx, L("Setlist Manager (Regions) Styled\nVersion ") .. VER .. "\n\n" .. L("A REAPER setlist controller for live performance."))
    reaper.ImGui_Separator(ctx)
    reaper.ImGui_Text(ctx, L("Original script by JuXReal"))
    if reaper.ImGui_Button(ctx, L("Open GitHub")) then
      V271.open_url_in_browser("https://github.com/JuXReal")
    end
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, "OK##about") then reaper.ImGui_CloseCurrentPopup(ctx) end
    reaper.ImGui_EndPopup(ctx)
  end

  if show_help_diag then
    local w,h = display_size()
    reaper.ImGui_SetNextWindowPos(ctx, w*0.5, h*0.5, reaper.ImGui_Cond_Appearing(), 0.5, 0.5)
    reaper.ImGui_SetNextWindowSize(ctx, math.floor(560*UI_SCALE), 0, reaper.ImGui_Cond_Appearing())
    reaper.ImGui_OpenPopup(ctx, L("Diagnostics"))
    show_help_diag = false
  end
  if reaper.ImGui_BeginPopupModal(ctx, L("Diagnostics"), true) then
    local keyboard_api_status = HAS_JS_VKEYS and "Available" or "Missing"
    reaper.ImGui_TextWrapped(ctx, L("Current Mode: ") .. mode .. L("\nStatus File: ") .. PATH_STATUS .. L("\nRegions Count: ") .. tostring(#regions) .. L("\nSetlist Entries: ") .. tostring(#setlist.entries) .. L("\nKeyboard API: ") .. keyboard_api_status)
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, "OK##diag") then reaper.ImGui_CloseCurrentPopup(ctx) end
    reaper.ImGui_EndPopup(ctx)
  end

  if V271.first_project_setup_pending and not V271.first_project_setup_opened and not V271.warning_popup_open then
    reaper.ImGui_OpenPopup(ctx, L("Project Setup"))
    V271.first_project_setup_opened = true
  end
  if V271.first_project_setup_pending and not V271.warning_popup_open and reaper.ImGui_BeginPopupModal(ctx, L("Project Setup"), true) then
    reaper.ImGui_TextWrapped(ctx, L("Welcome to Setlist Manager") .. "\n" .. L("Choose where setlists should be stored for this project."))
    local changed_path, new_path = reaper.ImGui_InputText(ctx, "##first_project_setlist_path", V271.quick_start_path or DIR_SET_DEFAULT, 512)
    if changed_path then V271.quick_start_path = new_path end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Browse…##quick_folder")) then
      INPUT.dir_set = V271.quick_start_path
      local picked = browse_for_dir()
      if picked then V271.quick_start_path = picked end
    end
    local _, use_all = reaper.ImGui_Checkbox(ctx, L("Use this folder for all projects"), V271.quick_start_use_global)
    V271.quick_start_use_global = use_all
    if reaper.ImGui_Button(ctx, L("Use default folder")) then V271.quick_start_path = DIR_SET_DEFAULT end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Continue")) then
      if V271.finish_first_project_setup() then reaper.ImGui_CloseCurrentPopup(ctx) end
    end
    reaper.ImGui_EndPopup(ctx)
  end

  if V271.recovery_data_pending and not V271.recovery_popup_opened and not V271.warning_popup_open and not V271.first_project_setup_pending then
    reaper.ImGui_OpenPopup(ctx, L("Recovery available"))
    V271.recovery_popup_opened = true
  end
  if V271.recovery_data_pending and not V271.warning_popup_open and not V271.first_project_setup_pending and reaper.ImGui_BeginPopupModal(ctx, L("Recovery available"), true) then
    reaper.ImGui_TextWrapped(ctx, L("An autosaved setlist was found for this project. Restore it?"))
    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, L("Restore")) then
      setlist = {name=V271.recovery_data_pending.name, entries=V271.recovery_data_pending.entries}
      local recovered_row = math.max(1, math.min(#setlist.entries, tonumber(V271.recovery_data_pending.current) or 1))
      current = find_song_index(recovered_row, 1) or find_song_index(recovered_row, -1) or 1
      SECTION_DURATION_BUFFER = {}
      V271.recovery_pending_snapshot = V271.snapshot_setlist()
      V271.recovery_pending_since = now()
      V271.recovery_data_pending = nil
      V271.recovery_popup_opened = false
      reaper.ImGui_CloseCurrentPopup(ctx)
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, L("Discard")) then
      if V271.recovery_data_pending.path then os.remove(V271.recovery_data_pending.path) end
      V271.recovery_data_pending = nil
      V271.recovery_popup_opened = false
      V271.recovery_pending = false
      V271.recovery_pending_snapshot, V271.recovery_pending_since = nil, nil
      reaper.ImGui_CloseCurrentPopup(ctx)
    end
    reaper.ImGui_EndPopup(ctx)
  end
end


-- ============================================================
-- SECTION 9 — HOTKEYS (IM FRAME)
-- ============================================================

local function set_transport_key_intercepts(enable)
  if not HAS_JS_VKEYS then return end
  enable = enable and true or false
  if enable == transport_key_intercepts_active then return end
  local delta = enable and 1 or -1
  for _, vk in ipairs(TRANSPORT_VKEYS) do
    pcall(reaper.JS_VKeys_Intercept, vk, delta)
  end
  transport_key_intercepts_active = enable
end

local function read_js_keydowns()
  if not HAS_JS_VKEYS then return nil end
  local cutoff = last_vkey_poll_time
  local poll_now = (reaper.time_precise and reaper.time_precise()) or os.clock()
  last_vkey_poll_time = poll_now
  local ok, a, b = pcall(reaper.JS_VKeys_GetDown, cutoff)
  if not ok then return nil end
  if type(a) == "string" then return a end
  if type(b) == "string" then return b end
  return nil
end

local function js_key_was_pressed(state, vk)
  if type(state) ~= "string" then return false end
  -- JS_VKeys_GetDown writes the virtual-key state at the zero-based
  -- byte offset (vk - 1), so Lua's one-based index is exactly vk.
  local value = state:byte(vk)
  return value ~= nil and value ~= 0
end

local function set_imgui_keyboard_config_for_frame()
  if not (reaper.ImGui_SetConfigVar and reaper.ImGui_ConfigVar_Flags and reaper.ImGui_ConfigFlags_NoKeyboard) then return end
  local flags = 0
  -- Always disable ImGui keyboard navigation in SHOW. This prevents arrow
  -- keys/Space from selecting or activating focused controls. When a text
  -- field is active, keyboard input is temporarily restored for typing.
  if mode == "SHOW" and not show_text_input_active_last_frame then
    flags = reaper.ImGui_ConfigFlags_NoKeyboard()
  end
  pcall(reaper.ImGui_SetConfigVar, ctx, reaper.ImGui_ConfigVar_Flags(), flags)
end

local function hotkeys_in_frame()
  -- Poll JS virtual keys every defer cycle so stale events are not replayed
  -- when the Setlist Manager window regains focus.
  local js_keys = read_js_keydowns()
  local io = reaper.ImGui_GetIO and reaper.ImGui_GetIO(ctx) or {}
  local wantTextInput = (io and io.WantTextInput) and true or false
  local anyItemActive = reaper.ImGui_IsAnyItemActive and reaper.ImGui_IsAnyItemActive(ctx) or false

  local windowFocused = true
  if reaper.ImGui_IsWindowFocused then
    local flags = reaper.ImGui_FocusedFlags_RootAndChildWindows and reaper.ImGui_FocusedFlags_RootAndChildWindows() or 0
    windowFocused = reaper.ImGui_IsWindowFocused(ctx, flags)
  end

  if not windowFocused then
    show_text_input_active_last_frame = false
    set_transport_key_intercepts(false)
    return
  end

  if mode == "SHOW" then
    show_text_input_active_last_frame = wantTextInput
    if wantTextInput then
      -- Text inputs own the keyboard while actively editing/searching.
      set_transport_key_intercepts(false)
      return
    end

    -- Without js_ReaScriptAPI we intentionally do not fall back to ImGui's
    -- arrow/Space navigation: NoKeyboard remains enabled, avoiding accidental
    -- button activation. Mouse/touch controls remain fully available.
    if not HAS_JS_VKEYS then
      set_transport_key_intercepts(false)
      return
    end

    -- ReaImGui keyboard navigation is disabled for this frame; the JS virtual
    -- key hook below handles only explicit transport shortcuts.
    set_transport_key_intercepts(true)

    local go_prev = js_key_was_pressed(js_keys, 38) or js_key_was_pressed(js_keys, 37)
    local go_next = js_key_was_pressed(js_keys, 40) or js_key_was_pressed(js_keys, 39)
    if go_prev then
      prev_song()
    elseif go_next then
      next_song()
    end

    if js_key_was_pressed(js_keys, 32) then
      local playing, paused = get_play_state()
      if playing then
        local e = setlist.entries[current]
        if not ad_hoc_region_idx and e and not is_divider(e) and e.loop then
          next_song(true)
        else
          reaper.OnPauseButton()
        end
      elseif paused then
        reaper.OnPauseButton()
      else
        play_selected_setlist_song()
      end
    end
    if js_key_was_pressed(js_keys, 78) then next_song() end -- N
    if js_key_was_pressed(js_keys, 80) then prev_song() end -- P
    if js_key_was_pressed(js_keys, 69) then mode = "EDIT" end -- E
    if js_key_was_pressed(js_keys, 72) then mode = "SHOW" end -- H
    if js_key_was_pressed(js_keys, 70) and mode == "SHOW" then V271.toggle_fullscreen() end
    return
  end

  -- EDIT mode uses ReaImGui shortcuts. Release the global JS interception.
  show_text_input_active_last_frame = false
  set_transport_key_intercepts(false)
  if wantTextInput or anyItemActive then return end

  if reaper.ImGui_IsKeyPressed(ctx, reaper.ImGui_Key_Space()) then
    local playing, paused = get_play_state()
    if playing then
      local e = setlist.entries[current]
      if not ad_hoc_region_idx and e and not is_divider(e) and e.loop then next_song(true) else reaper.OnPauseButton() end
    elseif paused then
      reaper.OnPauseButton()
    else
      play_selected_setlist_song()
    end
  end
  if reaper.ImGui_IsKeyPressed(ctx, reaper.ImGui_Key_N()) then next_song() end
  if reaper.ImGui_IsKeyPressed(ctx, reaper.ImGui_Key_P()) then prev_song() end
  if reaper.ImGui_IsKeyPressed(ctx, reaper.ImGui_Key_E()) then mode="EDIT" end
  if reaper.ImGui_IsKeyPressed(ctx, reaper.ImGui_Key_H()) then mode="SHOW" end
  if reaper.ImGui_IsKeyPressed(ctx, reaper.ImGui_Key_F()) and mode=="SHOW" then
    V271.toggle_fullscreen()
  end
end


-- ============================================================
-- SECTION 10 — MAIN LOOP
-- ============================================================

local function run_main_logic()
  -- Apply the independently configured scale before any window/layout sizing.
  sync_mode_ui_scale()

  local playing,_ = get_play_state()
  is_playing = playing

  if mode ~= prev_mode then
    if mode ~= "SHOW" and fullscreen then V271.set_fullscreen(false) end
    -- SHOW opens in Windowed mode. Fullscreen is an explicit user action only.
    prev_mode = mode
  end

  V271.check_project_and_regions()
  V271.recovery_tick(false)
  handle_remote()

  local flags = reaper.ImGui_WindowFlags_MenuBar()
  if fullscreen and mode == "SHOW" then
    local x, y, w, h = display_work_area()
    reaper.ImGui_SetNextWindowPos(ctx, x, y, reaper.ImGui_Cond_Always())
    reaper.ImGui_SetNextWindowSize(ctx, w, h, reaper.ImGui_Cond_Always())
    flags = flags
      | reaper.ImGui_WindowFlags_NoDecoration()
      | reaper.ImGui_WindowFlags_NoMove()
      | reaper.ImGui_WindowFlags_NoResize()
    if reaper.ImGui_WindowFlags_NoDocking then flags = flags | reaper.ImGui_WindowFlags_NoDocking() end
  else
    if V271.window_resize_pending or startup_resize_pending then
      local _, _, work_w, work_h = display_work_area()
      local target_w = math.floor(math.min(V271.window_w, work_w * 0.92))
      local target_h = math.floor(math.min(V271.window_h, work_h * 0.92))
      reaper.ImGui_SetNextWindowSize(ctx, target_w, target_h, reaper.ImGui_Cond_Always())
      V271.window_w, V271.window_h = target_w, target_h
      V271.window_resize_pending = false
      startup_resize_pending = false
      mark_settings_dirty()
    end
  end

  set_imgui_keyboard_config_for_frame()
  apply_theme()
  -- Keep one stable ImGui window ID across versions and EDIT/SHOW modes,
  -- while retaining the dynamic title shown in the title bar.
  local window_title = APP.."  "..VER.."  ["..mode.."]###SetlistManagerMainWindow"
  local visible, open = reaper.ImGui_Begin(ctx, window_title, true, flags)
  if visible then
    if reaper.ImGui_BeginMenuBar(ctx) then
      if reaper.ImGui_BeginMenu(ctx, L("File")) then
        if reaper.ImGui_MenuItem(ctx, L("Save")) then save_set() end
        if reaper.ImGui_MenuItem(ctx, L("Reload regions")) then scan_regions() end
        if reaper.ImGui_MenuItem(ctx, L("Refresh setlists")) then refresh_files() end
        if reaper.ImGui_MenuItem(ctx, L("Exit")) then open=false end
        reaper.ImGui_EndMenu(ctx)
      end
      if reaper.ImGui_BeginMenu(ctx, L("Settings")) then
        reaper.ImGui_Text(ctx, L("Language") .. ":")
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_Button(ctx, (UI_LANG == "EN" and "● " or "").."English") then UI_LANG = "EN"; mark_settings_dirty(); save_settings(true) end
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_Button(ctx, (UI_LANG == "RU" and "● " or "").."Русский") then UI_LANG = "RU"; mark_settings_dirty(); save_settings(true) end
        reaper.ImGui_Separator(ctx)
        -- ===== Setlist-Name (Puffer, nicht sofort live) =====
        local changed_name, nm = reaper.ImGui_InputText(ctx, L("Setlist name").."##setlist_name", INPUT.set_name or "", 256)
        if changed_name then INPUT.set_name = nm; settings_needs_apply = true end

        -- ===== Status-Pfad (Leader/Follower) =====
        if reaper.ImGui_InputText ~= nil then
          local changed_sp, sp = reaper.ImGui_InputText(ctx, L("HUD output file").."##hud_output_file", INPUT.status_path or "", 512)
if changed_sp then INPUT.status_path = sp; settings_needs_apply = true end
        end
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_Button(ctx, L("Browse…##status")) then
          local p = browse_for_status_path()
          if p then INPUT.status_path = normalize_path(p); settings_needs_apply = true end
        end

        -- ===== Startup-Disclaimer =====
        local _, new_warn = reaper.ImGui_Checkbox(ctx, L("Show startup disclaimer"), SHOW_WARNING)
        if new_warn ~= SHOW_WARNING then
          SHOW_WARNING = new_warn
          mark_settings_dirty()
        end

        reaper.ImGui_Separator(ctx)
        reaper.ImGui_Text(ctx, L("Setlist storage"))

        -- ===== Setlist-Ordner (Puffer) =====
        if reaper.ImGui_InputText ~= nil then
          local changed_dir, nd = reaper.ImGui_InputText(ctx, L("Setlist folder").."##setlist_folder", INPUT.dir_set or "", 512)
          if changed_dir then INPUT.dir_set = nd; settings_needs_apply = true end
        end
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_Button(ctx, L("Browse…##dir")) then
          local d = browse_for_dir()
          if d then INPUT.dir_set = normalize_path(d); settings_needs_apply = true end
        end
        local _, use_all_projects = reaper.ImGui_Checkbox(ctx, L("Use this folder for all projects"), INPUT.use_global_setlist_folder == true)
        if use_all_projects ~= (INPUT.use_global_setlist_folder == true) then
          INPUT.use_global_setlist_folder = use_all_projects
          settings_needs_apply = true
        end

        if reaper.ImGui_Button(ctx, L("Use default folder")) then
          INPUT.dir_set = DIR_SET_DEFAULT
          settings_needs_apply = true
        end
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_Button(ctx, L("Open in Explorer/Finder")) then
          local to_open = DIR_SET or DIR_SET_DEFAULT
          if reaper.CF_ShellExecute then
            reaper.CF_ShellExecute(to_open)
          else
            local cmd = is_windows() and ('start "" "'..to_open..'"') or ('open "'..to_open..'"')
            os.execute(cmd)
          end
        end

        -- ===== REAPER Web Browser Interface =====
        reaper.ImGui_Separator(ctx)
        reaper.ImGui_Text(ctx, L("WEB Browser Interface"))
        local changed_url, new_url = reaper.ImGui_InputText(ctx, L("WEB URL").."##web_url", INPUT.web_url or V271.WEB_URL or "", 1024)
        if changed_url then INPUT.web_url = new_url; settings_needs_apply = true end
        reaper.ImGui_TextWrapped(ctx, L("Enter the exact URL served by REAPER Web Browser Interface, e.g. http://192.168.1.10:8080/SetlistShow.html"))
        if reaper.ImGui_Button(ctx, L("Open Browser")) then
          local saved_url = V271.normalize_web_url(V271.WEB_URL)
          if saved_url then V271.open_url_in_browser(saved_url)
          else reaper.MB(L("Set a valid WEB URL in Settings → WEB Browser Interface first."), APP, 0) end
        end
        reaper.ImGui_SameLine(ctx)
        if reaper.ImGui_Button(ctx, L("Copy URL")) then
          local saved_url = V271.normalize_web_url(V271.WEB_URL)
          if saved_url then V271.copy_to_clipboard(saved_url)
          else reaper.MB(L("Set a valid WEB URL in Settings → WEB Browser Interface first."), APP, 0) end
        end

        -- ===== Independent UI scales =====
        local _, new_edit_scale = SliderNumber(L("EDIT UI scale"), UI_SCALE_EDIT, 0.8, 3.0)
        if new_edit_scale and math.abs(new_edit_scale-UI_SCALE_EDIT) > 1e-3 then
          UI_SCALE_EDIT = new_edit_scale
          V271.size_preset = "CUSTOM"
          if mode == "EDIT" then
            UI_SCALE = UI_SCALE_EDIT
            rebuild_fonts()
          end
          mark_settings_dirty()
        end

        local _, new_show_scale = SliderNumber(L("SHOW UI scale"), UI_SCALE_SHOW, 0.8, 3.0)
        if new_show_scale and math.abs(new_show_scale-UI_SCALE_SHOW) > 1e-3 then
          UI_SCALE_SHOW = new_show_scale
          V271.size_preset = "CUSTOM"
          if mode == "SHOW" then
            UI_SCALE = UI_SCALE_SHOW
            rebuild_fonts()
          end
          mark_settings_dirty()
        end

        -- ===== Repair-Helper =====
        if reaper.ImGui_Button(ctx, L("Repair missing entries by name")) then
          scan_regions()
          for _, e in ipairs(setlist.entries) do
            if (not R(e.region_idx)) and e.name then
              local rr = R_by_name(e.name)
              if rr then e.region_idx = rr.idx end
            end
          end
        end
        reaper.ImGui_Text(ctx, L("Tip: Use a network share for A/B sync."))

        -- ===== Apply & Save =====
        reaper.ImGui_Separator(ctx)
        if settings_needs_apply then
          reaper.ImGui_Text(ctx, L("Pending changes: not applied"))
        else
          reaper.ImGui_Text(ctx, L("Settings are up to date"))
        end

        if reaper.ImGui_Button(ctx, L("Apply")) then
          -- Übernehme Puffer → Live-Variablen
          if INPUT.set_name and INPUT.set_name ~= "" then
            setlist.name = INPUT.set_name
          end

          if INPUT.status_path and INPUT.status_path ~= "" and INPUT.status_path ~= PATH_STATUS then
            PATH_STATUS = INPUT.status_path
          end

          if INPUT.dir_set and INPUT.dir_set ~= "" then
            local chosen_folder = normalize_path(INPUT.dir_set)
            DIR_SET = chosen_folder
            if INPUT.use_global_setlist_folder then
              V271.GLOBAL_DIR_SET = chosen_folder
              V271.USE_GLOBAL_SETLIST_FOLDER = true
            else
              V271.USE_GLOBAL_SETLIST_FOLDER = false
              if V271.active_project and reaper.SetProjExtState then
                reaper.SetProjExtState(V271.active_project, V271.PROJECT_EXT_NS, "setlist_folder", chosen_folder)
              end
            end
            ensure_dir(DIR_SET)
            refresh_files()
          end
          INPUT.use_global_setlist_folder = V271.USE_GLOBAL_SETLIST_FOLDER
          local normalized_url = V271.normalize_web_url(INPUT.web_url or "")
          if normalized_url then
            V271.WEB_URL = normalized_url
            INPUT.web_url = normalized_url
          elseif tostring(INPUT.web_url or ""):match("%S") then
            reaper.MB(L("WEB URL must start with http:// or https:// and contain no spaces."), APP, 0)
            INPUT.web_url = V271.WEB_URL or ""
          else
            V271.WEB_URL = ""
            INPUT.web_url = ""
          end

          mark_settings_dirty()
          save_settings(true) -- sofort sichern
          settings_needs_apply = false
        end

        reaper.ImGui_SameLine(ctx, 0, math.floor(12*UI_SCALE))
        if reaper.ImGui_Button(ctx, L("Save Settings")) then
          save_settings(true)
          reaper.MB(L("Settings saved."), "Setlist Manager", 0)
        end

        reaper.ImGui_EndMenu(ctx)
      end
      if reaper.ImGui_BeginMenu(ctx, L("Help")) then
        if reaper.ImGui_MenuItem(ctx, L("Quick Start")) then show_help_quick = true end
        if reaper.ImGui_MenuItem(ctx, L("Shortcuts"))  then show_help_keys  = true end
        if reaper.ImGui_MenuItem(ctx, L("About & Support")) then show_help_about = true end
        if reaper.ImGui_MenuItem(ctx, L("Diagnostics")) then show_help_diag = true end
        if reaper.ImGui_MenuItem(ctx, L("Show disclaimer now")) then show_warning_pending = true end
        reaper.ImGui_EndMenu(ctx)
      end
      reaper.ImGui_EndMenuBar(ctx)
    end

    toolbar()
    if mode=="EDIT" then panel_edit() else panel_show() end
    draw_help_popups()
    hotkeys_in_frame()
    V271.poll_window_geometry(not open)
    -- ReaImGui closes the scope automatically when Begin() returns false;
    -- End() is paired with Begin() only for visible frames.
    reaper.ImGui_End(ctx)
  else
    -- The window is collapsed/hidden: discard queued key events and release
    -- global virtual-key interception immediately.
    read_js_keydowns()
    show_text_input_active_last_frame = false
    set_transport_key_intercepts(false)
  end
  pop_theme()

  if not open then
    set_transport_key_intercepts(false)
    V271.recovery_tick(true)
    save_settings(true)
    return
  end

  -- If REAPER has already stopped at a region end and Continue is off,
  -- move silently to the next playable song.
  do
    if not playing and #setlist.entries > 0 then
      local e = setlist.entries[current]
      if e and not is_divider(e) and e.continue == false then
        local r = R(e.region_idx) or R_by_name(e.name)
        if r then
          local pos = (reaper.GetCursorPosition and reaper.GetCursorPosition()) or (reaper.GetPlayPosition() or 0)
          if pos >= (r.fin - TIME_EPS) and find_song_index(current + 1, 1) then
            goto_i(current + 1, false) -- selektieren & Cursor setzen, kein Autoplay
          end
        end
      end
    end
  end

  engine()
  status_write()
  
  if settings_dirty then save_settings(false) end
  return open, playing
end

local function main()
  local ok, open, playing = pcall(run_main_logic)
  if not ok then
    reaper.ShowConsoleMsg("Setlist Manager Error: " .. tostring(open) .. "\n")
    open = true -- Keep running even if error happened
    playing = select(1, get_play_state())
  end

  if playing then
    last_play_pos = reaper.GetPlayPosition() or 0
  else
    last_play_pos = (reaper.GetCursorPosition and reaper.GetCursorPosition()) or 0
  end

  if not open then return end
  reaper.defer(main)
end





-- ============================================================
-- SECTION 11 — INIT
-- ============================================================

if reaper.atexit then
  reaper.atexit(function()
    set_transport_key_intercepts(false)
    pcall(V271.recovery_tick, true)
    pcall(save_settings, true)
  end)
end

load_settings()
ensure_dir(DIR_SET_DEFAULT)
ensure_dir(V271.RECOVERY_DIR)
local initial_project = reaper.EnumProjects(-1, "")
if initial_project then
  V271.activate_project_context(initial_project, true)
else
  DIR_SET = DIR_SET_DEFAULT
  ensure_dir(DIR_SET)
  refresh_files()
  scan_regions()
  setlist = {name="My Set", entries={}}
  V271.last_saved_snapshot = V271.snapshot_setlist()
end
rebuild_fonts()
show_warning_pending = SHOW_WARNING

INPUT.status_path = PATH_STATUS or PATH_STATUS_DEFAULT
INPUT.dir_set = DIR_SET or DIR_SET_DEFAULT
INPUT.set_name = setlist.name or "My Set"
INPUT.use_global_setlist_folder = V271.USE_GLOBAL_SETLIST_FOLDER
INPUT.web_port = tostring(V271.WEB_PORT)
INPUT.web_url = V271.WEB_URL or ""
settings_needs_apply = false

reaper.defer(main)