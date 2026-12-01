# Setlist Manager v2.8 — Changelog

## v2.8 — Space Black, toolbar and WEB server integration

- Replaced the bundled Lua with the verified v2.7.1 fix2 source as the v2.8 base; preserved the existing setlist, recovery, region, divider, transport and Project Library logic.
- Applied an Apple Space Black graphite palette to the REAPER dark theme and WEB remote; retained the existing Light theme option.
- Moved SIZE into the top toolbar beside EDIT / SHOW and grouped SIZE + WEB toward the right edge. Removed the old floating bottom-right SIZE control.
- Fullscreen entry now snapshots the actual windowed dimensions; leaving fullscreen schedules restoration of that saved geometry. Geometry polling remains disabled while fullscreen is active.
- Renamed the WEB library refresh label to “Force Refresh” / “Принудительное обновление” without changing its command.
- Removed the manager-owned WEB port setting. The script now reads REAPER's `csurf_cnt` and `csurf_N` HTTP control-surface records through `get_config_var_string`, with a read-only `reaper.ini` fallback, and uses the configured port.
- The WEB action probes the selected host/port before opening the page, handles missing/stopped servers, and offers a port choice when multiple HTTP surfaces are configured. Opening and clipboard copy use the same URL.
- The local IP is resolved from the OS default-route interface; the old hard-coded en0/en1 and first-interface fallbacks were removed.
- Updated Russian installation guides and this changelog for v2.8.

## База сравнения

Исходный файл `Setlist_Manager_Regions.lua`, переданный в начале работы (внутренний `VER = 2.5`). Ниже перечислены крупные изменения за весь цикл доработок; это тематический changelog, а не построчный diff.

## v2.7.1 — workflow, recovery and onboarding

- Added first-project Quick Start for choosing a setlist folder; the default is `REAPER Resource Path/Setlist Manager/Setlists`.
- Added per-project folder selection with an option to use one global folder for all projects. Existing v2.7 shared-folder settings are migrated without moving or deleting existing setlists.
- Added project-specific Auto Recovery files under `REAPER Resource Path/Setlist Manager/Recovery`, using a project ID stored in Project ExtState plus a project-path fingerprint (so Save As copies do not share one recovery file). The recovery file is migrated when the open project changes path through Save As. Recovery is debounced, flushed on close/project switch where possible, and offered for restore/discard on next load.
- Added recovery of the current selected setlist row. A project should be saved at least once so its Project ExtState ID persists in the RPP file.
- Added SMALL / MEDIUM / BIG window presets with associated starting UI scales, a CUSTOM state for manual window resizing, and persistence of window size and independent EDIT/SHOW scales.
- SHOW now starts windowed. Fullscreen is an explicit user action.
- Added local WEB address button: detects the default-route local IP, shows configured port, copies the full URL and opens it in the default browser. The port is read from the active REAPER HTTP control-surface configuration.
- Added project-state polling for automatic region refresh in EDIT; retained Force Refresh for manual diagnostics.
- Pinned region heading, selection, bulk-color and Add Selected controls above the scrollable region list.
- Added original-project attribution to JuXReal in About & Support. No donation link or additional maintainer credit is included.
- Removed the `js_ReaScriptAPI` installer and installer dependencies from the release package. The extension remains optional and can be installed through ReaPack; Help → Diagnostics reports whether its keyboard API is available.
- Updated full and short Russian installation guides.

## 1. Setlist model and playback engine

- Added SECTION/DIVIDER entries as first-class setlist items with title, subtitle, color, alpha and optional duration.
- Dividers are not playable REAPER regions and are skipped by song navigation/transport logic.
- Divider durations are included in total show time and Estimated Set End.
- Preserved loading of legacy `.reaplaylist.txt` files and added persistence for new divider fields.
- Added Project Library playback for project regions not already included in the current setlist.
- Ad-hoc library playback does not insert or reorder setlist items; it is bounded by the selected region and has no misleading set-end ETA.
- Improved handling of pause/resume, Continue, Loop, region boundaries and song navigation.

## 2. Region and divider colors

- Added region color editing in the manager and synchronized region color display with the REAPER project timeline.
- Added RGBA editing with alpha control for manager rows; region alpha is stored in project ExtState because native REAPER marker colors are opaque RGB.
- Corrected ReaImGui packed RGBA conversion so picker values match rendered row colors.
- Added per-divider color and alpha editing and contrast-aware foreground text.
- Added multi-region selection in EDIT (modifier-click/range selection), bulk color editing and Add Selected.
- Improved current-song emphasis in SHOW.

## 3. Clocks and show-time calculation

- Added live Region Clock starting at zero for the active/selected region.
- Added Estimated Set End based on the computer's local time and remaining show duration, displayed as `HH:MM`.
- Remaining-time calculation includes the unplayed tail of the current song, following songs and divider durations.
- Looping and ad-hoc library playback suppress a misleading fixed end-time estimate.

## 4. GUI, layout and themes

- Added independent EDIT and SHOW UI scales with range 0.8–3.0 and working font scaling.
- Added Dark/Light theme, English/Russian desktop interface and independent WEB language selection per browser.
- Added resolution-aware fullscreen work area that avoids the macOS menu bar.
- Added editable section duration, compact Project Library rows and responsive WEB transport.
- Fixed ReaImGui Begin/End scope handling and collapsed-window behavior.
- Improved SHOW keyboard transport so directional navigation does not move focus between GUI controls.

## 5. Keyboard control

- Added SHOW transport shortcuts: arrows for previous/next, Space for Play/Pause/Resume, plus P/N and F.
- Uses `js_ReaScriptAPI` virtual-key interception when installed; text fields retain normal typing behavior.
- Mouse/touch/WEB operation remains available when the optional extension is missing.

## 6. WEB Remote

- Added responsive `WEB/SetlistShow.html` for desktop, tablet and phone through REAPER Web Browser Interface.
- Added live status, setlist rows, dividers, Region Clock, Estimated Set End, transport commands and Project Library playback.
- Added RU/EN language switch stored per browser/device.
- Connected the page to the existing `SetlistMgrRemote` command channel and publishes status through `SetlistMgrWeb` ExtState.
- Arranged WEB transport with Prev / Stop / Next on one row and a wide Play/Pause button below.
- Added a manager toolbar shortcut that copies and opens the local WEB URL.

## 7. Compatibility and release contents

- Preserved legacy setlist loading and added a repair helper for missing region references.
- Kept global preferences, project-specific ExtState, recovery files and named `.reaplaylist.txt` files separate.
- The release contains the Lua manager, WEB page, full and short Russian guides, and this changelog.
- `js_ReaScriptAPI` is not bundled. Install it via ReaPack only if local SHOW arrow/Space transport is needed.
