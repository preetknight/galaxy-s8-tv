# Galaxy S8 → Plug-and-Play 4K 60Hz Android TV Box (`galaxy-s8-tv`)

<p align="center">
  <img src="assets/galaxy_tv_preview.png" alt="Galaxy TV 60 FPS Boot & HDMI Hotplug Animation" width="800" />
</p>

Turn a rooted **Samsung Galaxy S8 (`SM-G950F` / `dreamlte`, Exynos 8895, Android 9 Pie / Linux 4.4.111)** into a silent, zero-maintenance, **portable plug-and-play 4K 60Hz Android TV box** that works safely on **any TV, monitor, or USB-C HDMI hub** — complete with:

- **Universal Multi-TV DisplayPort Auto-EDID + Smart `4096×2160` → `3840×2160` 16:9 Switcher** — connects cleanly to 4-lane 4K60 OLEDs (LG G5), 2-lane 4K30 hubs, and 1080p/720p TVs (e.g. Bush 24" LED) with **zero `0×0` RescueParty crashes** and **zero side black bars**
- **Universal Zero-Black-Crush HDMI Calibration (`0–255 → 16–235`)** — cures Exynos 8895's `AVI DB3 = 0x00` (`Q=0`) black-crush bug in SurfaceFlinger so every TV on `Video Range = Auto` gets true 0.000-nit OLED blacks and full shadow detail
- **60 FPS "Galaxy TV" Boot & HDMI Hotplug Splash + 48 kHz Cinema Bass Chime** — holds pure `#000000` black until both HDMI display and `TYPE_HDMI` audio are continuously stable for `2.8s`, then plays the animation straight to TV before launching Glass TV Launcher
- **System-Wide Apple TV / Google TV Center Zoom + Crossfade App Transitions** — Android 9 vendor RRO replacing sluggish One UI phone slides
- **100% Offline BLE TV Remote IR Setup (18 Profiles, Works on Both Genuine Google TV Remotes & `ZTKA-IR57` Clones)** — LG, Bush / UMC UK (`24/207I` `NEC 0x007F`), Bush Vestel (`RC5`), Samsung, Sony, TCL, Hisense, Vizio, Philips, Panasonic, Toshiba, Xiaomi + Find My Remote buzzer
- **5.7 KB Native Linux 4.4 `/dev/uinput` Virtual Mouse + App Shortcuts + Physical & Wi-Fi Find My Remote** — Star (★) toggles 60 FPS cursor, YouTube → TizenTube Cobalt, Netflix → Nuvio, S8 side Volume Up / Bixby rings the remote, LAN web UI at `http://galaxys8tv.local:8765`
- **Hardware Internal AMOLED Off (`powerMode=0`) with 6-Second Auto-Off Self-Heal** — kills phone screen power while HDMI stays live (**touchscreen digitizer stays 100% intact** for phone use when unplugged!)
- **Locked Silent Mode + Hardware Vibrator Kill + Samsung HDMI/DeX Toast Blocker + 80%/75% Battery Protection + Permanent OTA Blocker**

> Companion project to [`preetknight/pixel8-android-tv`](https://github.com/preetknight/pixel8-android-tv), backported and hardware-engineered specifically for Samsung Exynos 8895 / Android 9 / Linux 4.4.

---

## Feature Summary & Hardware Reality Check

| Capability | Implementation on Galaxy S8 (`SM-G950F`) |
| :--- | :--- |
| **Max HDMI Output** | **4K `3840×2160 @ 60Hz`** (4-lane HBR2) on 4K TVs, **`3840×2160 @ 30Hz`** on 2-lane hubs, **`1920×1080 @ 60Hz`** on 1080p TVs — 100% automatic |
| **UI Resolution** | Crisp **`2560×1440` QHD 16:9 landscape** (`wm size 2560x1440`, `wm density 420`), immersive full-screen, `HideStatusBar` daemon |
| **Black-Level Accuracy** | `SurfaceFlinger` transaction `1015` affine matrix (`0.85882354` gain + `0.06274510` offset) maps Full `0–255` → Limited `16–235` on HDMI, reset to identity on unplug |
| **Boot & Hotplug Splash** | `com.preetknight.galaxytvsplash` (`HomeRouterActivity` + `SplashActivity`) — 60 FPS animated `"Galaxy TV"` + 48 kHz cinema chime routed strictly to `AudioDeviceInfo.TYPE_HDMI` |
| **HDMI Audio Auto-Heal** | `S8OledPower fixhdmi` calls `IAudioService.setWiredDeviceConnectionState(0x400, 1, ...)` to cure Samsung S8's `ch_hdmi_audio=67108864` DVI-race speaker fallback |
| **App Transitions** | `SamsungTVAnimationsOverlay.apk` placed top-level in `/vendor/overlay/` (Android 9 non-recursive `idmap --scan`, `u:object_r:vendor_overlay_file:s0`) — 12/12 `STATE_ENABLED_STATIC` |
| **Silent & Zero Vibration** | Early boot `max77865-haptic` driver unbind + `/sys/class/timed_output/vibrator/*` locked `0` (`0444`) + `sec-vibrator-1-0` stopped + `RINGER_MODE_SILENT = 0` + 0-byte systemless UI audio silencers |
| **No Samsung DeX / HDMI Toasts** | `appops set android TOAST_WINDOW ignore` silences Samsung's 20.5-second `"HDMI connected"` / `"Can't start Samsung DeX"` toast spam |
| **Remote Control & Mouse** | Google TV Voice Remote (`18d1:9451`, genuine & `ZTKA-IR57` clones): Android 9 keylayout unmaps Vol/Mute/Star/YT/Netflix so TV IR never changes phone volume; `tv_mouse` handles 60 FPS cursor & shortcuts |
| **Offline BLE TV IR Setup** | `TvRemoteIrSetup_S8.apk` — Android 9 legacy GATT APIs, skips Samsung's 1ms fake cached `onMtuChanged`, uses universal `Type 0x03` IR payloads so clone remotes never freeze |
| **Internal AMOLED & Battery** | `S8OledPower off` sets built-in Display 0 to hardware `powerMode=0` (with 6s self-heal watchdog) while keeping touchscreen intact; `98-battery-limit80.sh` locks charging between **75%–80%** via `batt_slate_mode`; 30s auto-sleep when unplugged |

### Honest Hardware Limitations (Exynos 8895)
- **SDR 8-bit HDMI Output Only:** The Exynos 8895 `displayport` controller (`Linux 4.4.111`) lacks DP 1.4 HDR10 Static Metadata InfoFrame (`SDP 0x87`) and BT.2020 colorimetry TX registers. Players like **Nuvio** and **TizenTube Cobalt** run smooth 4K60 SDR (with zero black crush via our `16–235` SurfaceFlinger matrix). For native 4K HDR10 + HLG, see [`pixel8-android-tv`](https://github.com/preetknight/pixel8-android-tv).
- **Power Supply:** Standard TV USB 2.0 ports (`5V 0.5A / 2.5W`) cannot reliably feed both S8 + a USB-C HDMI hub during video streaming. Use a compact `15W–20W` USB-C PD charger plugged into the hub's PD port — our **80%/75% `batt_slate_mode` limiter** protects battery health for 24×7 plugged-in operation.
- **Physical Power Button:** While HDMI is connected, avoid pressing S8's physical Power button (Android sleeps both phone and HDMI). If the phone display ever wakes up, simply leave it alone — `99-hdmi-tv.sh` automatically powers off only the internal AMOLED within **6 seconds**.

---

## Key Engineering Fixes Solved in This Repo

1. **Universal Multi-TV Crash Prevention (Exynos 8895 `forced_resolution` Kernel Bug):**
   - Disassembly of Exynos 8895's `displayport` driver (`edid_update()` / `edid_use_default_preset()`) revealed that writing any preset `>= 0` (e.g. `31` for `3840×2160@60`) to `/sys/class/dp_sec/forced_resolution` **clears `edid_support_match` for all 33 other presets**.
   - On any 2-lane (`14 02`, `360 MHz` max) USB-C hub or 1080p TV, bandwidth validation rejects `31` (`594 MHz`) while every other preset is masked out → DisplayPort exposes **0 modes (`0×0`)** → `DisplayContent.<init>` throws `IllegalArgumentException: width and height must be positive` → bootloop → **Android RescueParty Recovery**.
   - **Our Fix:** Boot (`10-hdmi-16x9.sh`) and unplug **always keep `forced_resolution = -1` (Auto-EDID)**. Only if a connected TV actually negotiates `4096×2160` (17:9 Cinema 4K, e.g. LG OLED G5/C-series), `99-hdmi-tv.sh` inspects its active FPS, triggers the kernel's built-in 100ms virtual HPD switch (`forced_resolution_store`) to the exact same pixel-clock 16:9 `3840×2160` preset (`31` @60Hz / `30` @50Hz / `25` @30Hz / `24`/`23` @25/24Hz), and **immediately resets `forced_resolution` back to `-1`** (which returns in-kernel without firing HPD, keeping the active 16:9 session rock-solid while guaranteeing any subsequent TV hot-swap starts in safe Auto-EDID).
2. **`ZTKA-IR57` Clone Google TV Remote Compatibility:**
   - Clone remotes freeze/watchdog-crash their MCU on `D343BFC3` `Type 0x02` headers (`HID` disconnects 20s later on supervision timeout) and return GATT `status=3` if `18030002` (Find My Remote) is written with `WRITE_TYPE_DEFAULT`.
   - **Our Fix:** `IrEncoder.java` encodes **all** protocols (NEC, RC5, Samsung NECx2, Sony SIRC, Panasonic, RCA-38) using universal **`Type 0x03`** (`intro_pairs + repeat_pairs`), and `BleIrProgrammer.java` inspects `PROPERTY_WRITE` to select `WRITE_TYPE_NO_RESPONSE` automatically while skipping Samsung Android 9's instant cached `<60ms` `onMtuChanged` callback.
3. **Android 9 `libinput.so` & Vendor RRO Quirks:**
   - Removed Android 10+ `WAKE` flags from `Vendor_18d1_Product_9451.kl` (Android 9 `libinput.so` silently discards the entire keylayout if an unknown flag is present).
   - Placed `SamsungTVAnimationsOverlay.apk` directly at `/system/vendor/overlay/SamsungTVAnimationsOverlay.apk` (Android 9 `idmap --scan` is non-recursive) with `u:object_r:vendor_overlay_file:s0`.

---

## Repository Structure

```text
galaxy-s8-tv/
├── assets/
│   └── galaxy_tv_preview.png                 # Preview of the 60 FPS Galaxy TV splash
├── apps/
│   ├── galaxy_tv_splash/                     # 60 FPS "Galaxy TV" boot/hotplug splash + HomeRouterActivity + chime
│   ├── tv_ir_setup/                          # Offline BLE TV Remote IR Setup (18 brands incl. LG, Bush/UMC 24/207I, Vestel)
│   └── tv_anim_overlay/                      # Apple TV / Google TV Zoom+Fade framework transition RRO
├── java/
│   ├── S8OledPower.java                      # AMOLED hardware off/on, locked silent mode, HDMI audio auto-heal
│   └── HideStatusBar.java                    # Status bar, clock & notification icon suppressor daemon
├── remote/
│   ├── tv_mouse/                             # Static AArch64 Linux 4.4 /dev/uinput mouse + shortcuts + LAN FMR beacon
│   │   ├── tv_mouse.c
│   │   ├── fmr_beacon.c
│   │   └── link_aarch64.py
│   └── find_remote/                          # Local HTTP :8765 Find My Remote web UI + CGI scripts
├── magisk/
│   └── s8_tv_box/                            # Magisk module (keylayouts, Android 9 vendor RRO, silent UI sounds)
├── scripts/
│   ├── 10-hdmi-16x9.sh                       # post-fs-data.d: safe Auto-EDID (-1) + early hardware vibrator kill
│   ├── 98-battery-limit80.sh                 # service.d: 80% / 75% batt_slate_mode battery protection
│   └── 99-hdmi-tv.sh                         # service.d: universal multi-TV HDMI daemon & self-healing watchdog
├── build/                                    # Prebuilt APKs, DEX helpers, static AArch64 daemons, & Magisk ZIP
├── build.sh                                  # Reproducible build script (requires Android SDK + clang + python3)
└── install.sh                                # One-command ADB deployment script
```

---

## Prerequisites & Quick Install

### Prerequisites
- Rooted **Samsung Galaxy S8 (`SM-G950F` / `dreamlte`, Android 9 Pie)** with **Magisk**
- Recommended companion Magisk modules on S8:
  - [`BluetoothLibraryPatcher`](https://github.com/3arthur6/BluetoothLibraryPatcher) (preserves BT pairings across reboots on rooted Samsung Exynos)
  - `liboemcrypto_disabler` (Widevine L3 fallback for unlocked bootloaders)
- Recommended TV Launcher & Keyboard (installed separately):
  - **Glass TV Launcher** (`com.preetknight.glasstv`) — launched automatically after `GalaxyTVSplash`
  - **LeanKeyboard** (`org.liskovsoft.androidtv.rukeyboard`)
  - **TizenTube Cobalt** (`io.gh.reisxd.tizentube.cobalt`) & **Nuvio** (`com.nuvio.tv`) for YouTube / Netflix remote buttons

### Option A: Deploy Prebuilt Artifacts (Fastest)
```bash
git clone https://github.com/preetknight/galaxy-s8-tv.git
cd galaxy-s8-tv

# Connect Galaxy S8 via USB or Wi-Fi ADB, then run:
./install.sh -s <DEVICE_SERIAL_OR_IP:5555>

# Reboot to activate Magisk module, RRO animations, and boot scripts:
adb -s <DEVICE_SERIAL_OR_IP:5555> reboot
```

### Option B: Rebuild Everything From Source
Requires `clang`, `python3`, JDK 17+, and Android SDK (`build-tools` + `platforms/android-*`):
```bash
./build.sh
./install.sh -s <DEVICE_SERIAL_OR_IP:5555>
```

---

## Remote Controls & Shortcuts

| Button | Action |
| :--- | :--- |
| **Power / Vol+ / Vol− / Mute** | Direct **hardware IR** to your TV (program in **TV Remote IR Setup** — 0.6s offline BLE flash; Android volume is unmapped so phone ringtone/media stays locked) |
| **Star (★)** or **Double-Mute** | Toggle **60 FPS Kernel Virtual Mouse** (D-Pad moves cursor with smooth acceleration, OK clicks, Back exits) |
| **YouTube** | Launch **TizenTube Cobalt** |
| **Netflix** | Launch **Nuvio** |
| **S8 Side Vol Up / Bixby** | **Find My Remote** — rings Google TV remote buzzer for 30s |
| **S8 Side Vol Down** | Stop remote buzzer |
| **Any Phone / Laptop on LAN** | Open `http://galaxys8tv.local:8765` (or `http://<S8_IP>:8765`) to ring the remote over Wi-Fi |

---

## Supported TV Brands in Offline IR Setup (`TvRemoteIrSetup_S8.apk`)

All profiles use universal `Type 0x03` carrier-cycle payloads tested on both official Google TV remotes and `ZTKA-IR57` clones:

- **LG TV** (`NEC 0x04` — OLED G/C/B, QNED, NanoCell, WebOS)
- **Bush / UMC UK `24/207I`** (`NEC 0x007F` — UMC Slovakia: Bush 207I, Blaupunkt UK, Sharp EU, plus 6 alternate UMC/CVTE `0x007F` / `0x00BF` / `0x027D` profiles)
- **Bush / Vestel / Finlux / Hitachi UK** (`RC5 0x01`, `RC5 0x00`, `RC5 0x03`, `NEC 0x08`)
- **Samsung TV** (`NECx2 0x07` — QLED, OLED, Crystal UHD, Tizen)
- **Sony Bravia** (`SIRC 12-bit 40 kHz`)
- **TCL / iFFALCON** (`RCA-38` & `NEC 0xC7EA`)
- **Hisense / Vizio / OnePlus** (`NEC 0x04BF` & `NEC 0x04`)
- **Philips** (`RC5 0x00`), **Panasonic** (`Kaseikyo 48-bit`), **Toshiba** (`NEC 0x40`), **Xiaomi / Mi / Redmi** (`NEC 0x86`)
- **Reset to Bluetooth** (clears remote IR flash)
