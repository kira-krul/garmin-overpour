# Over Pour — Garmin Connect IQ Pour-Over Coffee Timer

## What it does

Brewing timer for pour-over coffee (v60, etc.). User defines recipes with pour/wait steps, selects one, and the app guides through the brew with haptics and visual feedback.

**Core flow**: IDLE → COUNTDOWN (3s) → BREW (100ms tick) → DONE. BREW ↔ PAUSED via SELECT. BACK exits to IDLE.

**Haptics**: strong vibe on step start; 3 light vibes as prep alert 3s before next pour; strong vibe again at pour start; strong vibe on brew done.

**Visuals**: Fenix 7s (240×240 round MIP, muted color). Full-circle fill with progress ring. Pour = pale orange bg / dark red ring. Wait = pastel green bg / dark green ring. Text shows label, amounts, time remaining, rate.

**Weight progress bar**: Bottom-up fill inside the circle, more saturated color than background. Pour = richer orange (`230,130,60`), Wait = richer green (`80,200,80`). White horizontal line marks the step target — current step's weight goal in pour view, next step's weight goal in wait view.

## Project structure

```
source/
├── OverPourApp.mc          # AppBase: state machine, recipes, storage
├── OverPourView.mc         # View: idle/countdown/brew/paused/done screens
├── OverPourDelegate.mc     # Input: SELECT/BACK/swipe/menu, timer callbacks
├── RecipeMenuDelegate.mc   # CheckboxMenu for recipe selection
├── Recipe.mc               # Step/Recipe data models, parse/serialize
└── Storage.mc              # Persistent Storage + Properties loading
resources/
├── drawables/drawables.xml # Launcher icon
├── layouts/layout.xml      # Empty (all manual drawing)
├── settings/settings.xml   # Connect IQ Properties (recipes)
└── strings/strings.xml     # UI text
manifest.xml                # App config (type, devices, SDK, entry class)
monkey.jungle               # Build config
Makefile                    # Build automation
.envrc                      # GARMIN_SDK_HOME + developer key
developer_key.der           # DER private key (gitignored)
```

## manifest.xml

- `type="watch-app"`, `entry` = AppBase class name
- `id` = UUID (temporary; real one from Garmin store)
- `<iq:products>` = target devices (fenix7s, fenix7spro, etc.)
- `<iq:permissions>` = API access (vibration, etc.)

## Device IDs and part numbers

- `fenix7spro` (main testing device) → fēnix 7S Pro / Solar / Dual Power (006-B4374-00) — 240×240 MIP, API 5.2
- `fenix7s` → fēnix 7S (006-B3905-00, 006-B3908-00) — 240×240 MIP, 64 colors, API 5.2
- `fenix7` → fēnix 7 / quatix 7 — 260×260 MIP, API 5.2
- `fenix7pro` → fēnix 7 Pro — 260×260 MIP, API 5.2
- `fenix7pronowifi` → fēnix 7 Pro Solar (no Wi-Fi) — 260×260 MIP, API 5.2
- Solar variants share IDs with standard; include both base and Pro in `<iq:products>` for store

## Build and deploy

**SDK**: `GARMIN_SDK_HOME` env var (set via `.envrc`), binaries in `$GARMIN_SDK_HOME/bin/`

**Tools**: `monkeyc` (compiler), `monkeydo` (deploy to simulator), `connectiq` (simulator GUI)

**Compiler flags**: `-d <device>`, `-f <jungles>`, `-o <output>`, `-y <key>`, `-r` (release), `-e` (package .iq for all devices), `-l <level>` (typecheck 0-3)

**Dev key**: `openssl genrsa 4096` → `openssl pkcs8 -topk8 -nocrypt -in key -out key.der -outform DER`

**Build**:
```bash
source .envrc
make build                     # .prg for fenix7s
monkeyc -e -f monkey.jungle -o OverPourApp.iq -y developer_key.der  # .iq store archive
```

**Deploy**:
- Store (preferred): upload `.iq` to developer.garmin.com/connect-iq/submit-an-app/, get link from apps.garmin.com/developer/dashboard, open on phone → Connect IQ app → Bluetooth install
- USB (MTP): OpenMTP on Mac, close Garmin Express, copy `.prg` to `GARMIN/APPS/`

**Simulator**: `make simulator` (start GUI), `make run` (build + deploy). Simulator must be running first.

## Monkey C essentials

- `using` for imports; classes extend AppBase/View/BehaviorDelegate
- Resources: `Rez.Strings.Name`, `Rez.Drawables.Name`, `Rez.Layouts.Name`
- `WatchUi.requestUpdate()` triggers `onUpdate` redraw
- `WatchUi.pushView(view, delegate, WatchUi.SLIDE_UP)` / `popView(WatchUi.SLIDE_IMMEDIATE)`
- `initialize()` calls base initialize

**Gotchas**:
- `null` not `nil`; `==` is identity for Strings — use `.equals()`
- C-style `for`; no `for ... in`; `.add()` not `.append()` for arrays
- `String` can't use `[]`; no `split()`/`trim()` — custom `splitString()`/`trimString()`
- `String.find()` takes 1 arg; `toInteger()` doesn't exist — use `toLong()`/`toNumber()`
- `COLOR_GRAY` doesn't exist — use `COLOR_DK_GRAY`
- `dc.arc` doesn't exist — use `dc.drawArc`; `fillArc` → `drawArc` with `setPenWidth`
- `Timer.start()` callback: `() as Void` signature
- `WatchUi.popView()` requires transition arg; `menu.addItem()` requires Symbol ID
- Integer division truncates — `* 1.0` for float
- Dict keys: symbols (`:key`) or strings
- `CheckboxMenu` uses `CheckboxMenuItem` with `getId()` for selection index

**View lifecycle**: `onLayout(dc)` (once) → `onShow()` → `onUpdate(dc)` (redraw) → `onHide()`

**Delegate**: `onSelect()`, `onBack()` (return false to exit), `onSwipe()`, `onKey()`, `onMenu()` (long press), `onPreviousPage()` (left swipe)

## Recipe format

Recipes defined as delimited strings in `resources/settings/settings.xml` via Connect IQ Properties. Steps separated by `.` (period):

```
P <amount>g <duration>s. W <duration>s
```

- Pour: `P 30g 15s` — 30g pour, 15s duration
- Wait: `W 30s` — 30s wait
- Label, targetWeight, startTime are dropped — startTime and targetWeight are computed sequentially from the step order
- `stripUnit()` removes `g`/`s` suffixes before `toNumber()`

`Recipe.parseSteps()` splits on `.`, parses each step by type. `Recipe.toStepsString()` / `Step.toStepsString()` for serialization.

Example (Standard 1:15): `P 30g 15s. W 30s. P 120g 20s. W 30s. P 120g 20s. W 45s`

## Data model

**Step**: type (0=pour, 1=wait), amount (g, null for waits), duration (s). `isPour()`/`isWait()` helpers. `toDict()`/`fromDict()` for Storage.

**Recipe**: name (string), steps (Step[]). `getTotalWeight()` sums pour amounts. `getTotalDuration()` sums all step durations. `toDict()`/`fromDict()` for Storage.

## App state machine

States in `OverPourApp.mc`: `STATE_IDLE`(0), `STATE_COUNTDOWN`(1), `STATE_BREW`(2), `STATE_PAUSED`(4), `STATE_DRAWDOWN`(5), `STATE_DONE`(3).

- IDLE: shows recipe name or "Select recipe"; SELECT → COUNTDOWN
- COUNTDOWN: 3s with light vibes; reaches 0 → BREW
- BREW: 100ms tick timer; SELECT → PAUSED; last step done → DRAWDOWN
- PAUSED: "Paused" overlay; SELECT → BREW
- DRAWDOWN: running timer (mm:ss), SELECT → DONE; BACK → IDLE
- DONE: shows total brew time at which drawdown stopped; SELECT → IDLE
- Any state → IDLE: BACK

`totalBrewElapsed` accumulates across all brew steps (incremented 0.1s per tick). `drawdownElapsed` counts seconds in the drawdown state.

## State persistence

`onStart(s)` / `onStop(s)` dictionary. Symbol keys: `:recipes`, `:selectedRecipeIndex`, `:state`, `:brewElapsed`, `:brewStep`. `s == null` means fresh launch — load from Storage.

**Storage**: `Toybox.Application.Storage` key-value. `Storage.getValue(key)` / `setValue(key, value)`. Supports `Lang.Array` and `Lang.Dictionary`. `Storage` class wraps this + `Properties.getValue()` for recipe defaults. First load: Properties. Subsequent: Storage if recipe count/names match (avoids stale data).

## Vibration API

`Attention.vibrate([new Attention.VibeProfile(onMs, offMs)])` — sequence of on/off pairs.
- Light: 25ms on / 100ms off
- Strong: 75ms on / 200ms off
- `lightVibrate3()`: 3 pulses, 300ms gaps

## Timer API

`Timer.start(method(:callback), intervalMs, repeat)`. Brew: 100ms repeat. Countdown: 1000ms repeat. Prep alert: one-shot.

## References

- **Developer portal**: https://developer.garmin.com/connect-iq/
- **API reference**: https://developer.garmin.com/connect-iq/api-ref/
- **Monkey C guide**: https://developer.garmin.com/connect-iq/monkey-c-guide/
- **Device reference**: https://developer.garmin.com/connect-iq/device-reference/
- **Vibration** (Toybox.Attention): https://developer.garmin.com/connect-iq/api-ref/v4.5/-garmin-connect-iq-api-/Toybox/Attention/index.html
- **Timer** (Toybox.Timer): https://developer.garmin.com/connect-iq/api-ref/v4.5/-garmin-connect-iq-api-/Toybox/Timer/index.html
- **Storage** (Toybox.Application.Storage): https://developer.garmin.com/connect-iq/api-ref/v4.5/-garmin-connect-iq-api-/Toybox/Application/Storage/index.html
- **Graphics** (Toybox.Graphics): https://developer.garmin.com/connect-iq/api-ref/v4.5/-garmin-connect-iq-api-/Toybox/Graphics/index.html
- **Starter template**: https://github.com/farmisen/garmin-app-starter

## Acaia Lunar 2021 BLE Protocol

**Device**: Acaia Lunar 2021 (not Pyxis, not original Lunar)
- Device UUID (macOS CoreBluetooth): `344BA781-DF62-1668-EC3D-8581583AB366`
- Device name: `ACAIAL195CA` (prefix `ACAIA`)
- Uses **standard HIDS** service, NOT custom Acaia service

**Service/Characteristic**:
- Service: `1820` (HIDS — Human Interface Device Service)
- Characteristic: `2A80` (Report — Write w/o Response + Notify)
- CCCD descriptor: `2902` (Client Characteristic Configuration Descriptor)
- **Single characteristic** handles both commands (write) and weight data (notify)

**Protocol**: pyacaia-style (EF DD magic, NOT btscale-style DF 78 with XOR)
- Frame: `EF DD msgType payload... cksum1 cksum2`
- No length byte — total frame = 5 + payloadLen bytes
- Payload starts at byte index 3, checksums at end
- cksum1 = even-index payload bytes summed, cksum2 = odd-index payload bytes summed (all & 0xFF)

**Message types**:
- `0x00` Heartbeat — payload `[2, 0]`
- `0x04` Tare — payload `[0]`
- `0x05` Weight response — payload `[lo, hi, ?, unit, ?, sign, ?, ?]` — value = ((hi<<8)|lo) / 10^unit
- `0x06` Get Settings — payload `[0]*16` (triggers settings notification)
- `0x07` Timer notification — payload decodes as minutes*60 + seconds + tenths
- `0x08` Button event — inner type at payload[0]: 0=tare, 5=start, 6=stop, 7=reset, 8=reset
- `0x0B` Identify — payload `[0x30..0x34]` (15 bytes, "012345678901234")
- `0x0C` Notify request — inner type `0x0C` with payload `[0,1, 1,2, 2,5, 3,4, 0x15,6]` (weight, battery, timer, key, setting)
- `0x0D` Timer control — payload `[0,0]`=start, `[0,1]`=reset, `[0,2]`=stop

**Connection sequence**:
1. Connect to device
2. Write CCCD `01 00` to enable notifications
3. Send Identify (0x0B) — triggers settings response (cmd 0x08)
4. Send Notify Request (0x0C) — enables weight/battery/timer notifications
5. Send Heartbeat (0x00) every ~2.75s to keep connection alive
6. Weight notifications arrive as msgType 0x05

**Weight decoding** (msgType 0x05):
- payload[0] = lo byte, payload[1] = hi byte → weightInt = (hi<<8)|lo
- payload[4] = unit (0=grams, 1=decigrams, 2=centigrams, 3=milligrams, 4=0.0001g)
- payload[5] = sign byte (bit 1 = negative)
- value = weightInt / 10^unit * (sign ? -1 : 1)

**pyacaia-style notification encoding** (for Notify Request):
- Inner event data: `len+1, weightType, weightArg, batteryType, batteryArg, timerType, timerArg, keyType, settingArg`
- Wrapped in `encode(12, payload)` → `EF DD 0C len+1 weightType... cksum1 cksum2`

**References**:
- pyacaia (Python): https://github.com/lucapinello/pyacaia
- btscale (JS, original Lunar — uses different DF 78 protocol): https://github.com/bpowers/btscale
- acaia-lunar-ble (Python, Lunar 2021): https://pypi.org/project/acaia-lunar-ble/
