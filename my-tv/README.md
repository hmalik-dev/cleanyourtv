# My TV: Living Room TV (TCL Smart TV Pro, Google TV 14)

My personal setup on top of CleanYourTV. Everything needed to put the TV back the way I like it.

| | |
| --- | --- |
| Model | TCL Smart TV Pro (G08, MediaTek MT9689), `tcl9618-user 14 UTT2.250416.001 AU14` |
| RAM | 2.4 GB |
| Launcher | Gathin TV Home 3.3 (`com.gathin.tvhome`), patched for US date format |
| Cast name | Living Room TV |

## Restore on a new or reset TV

1. On the TV: Settings > System > About > click "Android TV OS build" 7x, then Settings > System > Developer options > USB debugging ON.
2. On the Mac, in this `my-tv/` folder: `./setup.sh <TV-IP>` and accept the debugging popup on the TV. It installs the launcher, the winter theme and the Snowfall screensaver, debloats the TV, and reboots it.
3. On the iPhone: Wi-Fi 6E Mode off for the home network (see Notes).
4. Install the remaining apps and arrange the grid (below).

## Launcher (Gathin) customisations

- **US date format:** Home reads `MONDAY NOVEMBER 30` instead of `MONDAY 30 NOVEMBER`. Patched in `resources.arsc`: string `EEEE d MMMM` -> `EEEE MMMM d`, then re-signed.
  - `gathin-usdate.apk` is that patched build. It is signed with my own key, which is **not** in this repo (kept offline on my Mac).
  - Reinstalling Gathin with a *different* key wipes its layout. For a newer Gathin, re-patch the same string and sign with the same key.
- Remote helpers enabled: `InputKeyService` + `HomeKeyService` (Input and Home buttons).
- Screensaver: **Snowfall** (below). Fallback: Gathin `ClockDream` over the winter wallpaper.
- Animations at 0.5x (window / transition / animator).

### Launcher settings (on the TV, all defaults / Follow theme)

Apps per row **4** · Rows below dock **0** · Dock band opacity **100%** · Clock **System** · Wallpaper **Theme default** · Animations **On** · Advanced effects **Off**

### App order

```
Dock:  Netflix           | YouTube       | Hulu        | Disney+
Row 1: Peacock           | YouTube Music | discovery+  | HBO Max
Row 2: Prime Video       | Paramount+    | Apple TV    | NBA
Row 3: Google Play Store | Settings
```

Arrange: long-press OK on a tile > Move. OK picks up, arrows move, Back places, Back again finishes.

## Winter theme (`theme-winter/`)

A dark midnight-blue sky with sparse snowflakes, behind Home and behind the clock screensaver. It's a single still image, so it costs no CPU.

- `config.json`: `wallpaper`, `wallpaper_true_color` (fine with 2.4 GB RAM), `clock_wallpaper`, `clock_wallpaper_dim: 30`
- `wallpaper.jpg`: 1920x1080, ~100 KB
- `make_wallpaper.js`: regenerates it on any Mac with no installs: `osascript -l JavaScript make_wallpaper.js wallpaper.jpg`

Push it with the repo tool: `TV_HOST=<ip> tools/theme.sh my-tv/theme-winter`. Undo: `tools/theme.sh --reset`.

## Snowfall screensaver (`snowfall-screensaver/`)

My own tiny screensaver (12.7 KB APK, package `com.livingroom.snowfall`). Slow snow falls in three depth layers, with a few turning crystals, over the same midnight-blue sky, plus a clock and US date that move a little each minute. It runs at most 30 fps, only while the screensaver is up: about 17 MB of memory and ~14% of one core on this TV. No permissions, no network.

Install:

```sh
adb install -r snowfall-screensaver/snowfall.apk
adb shell 'settings put secure screensaver_components com.livingroom.snowfall/.SnowDream; settings put secure screensaver_default_component com.livingroom.snowfall/.SnowDream'
# TCL blocks sideloaded screensavers until they may auto-start (G08 op names), then save:
adb shell 'cmd appops set com.livingroom.snowfall AUTO_START allow; cmd appops set com.livingroom.snowfall ASSOC_START allow; appops write-settings'
```

Back to Gathin's clock: `settings put secure screensaver_components com.gathin.tvhome/.ClockDream`.

Build (JDK 17 + Android build-tools 34 + platform 34): `aapt2 link` the manifest, `javac -source 8 -target 8 -bootclasspath android.jar`, `d8 --min-api 26`, zip `classes.dex` in, `zipalign`, `apksigner sign`. The signing key wasn't kept, so to update it, uninstall it first (it has no data).

## Debloat

`setup.sh` disables TCL extras (ACR/ttvs, logkit, browser, channel plus, messagebox, usercenter, etc.), Google feedback, play games, calendar sync, setup wizard (`setupwraith`) and the stock launcher (`launcherx`). It removes Play Movies, the ambient screensaver, Fox One and Twitch. (discovery+ is kept: it is on Home.)

**Never disable** `com.google.android.apps.mediashell` (Cast), `com.google.android.gms`, `com.google.android.tv.remote.service` (phone remote) or `com.google.android.katniss` (voice).

## Notes / lessons

- After re-enabling Cast (`mediashell`), **reboot**. Starting it by hand leaves Cast half-running.
- On this TV, Cast authenticates with its built-in MediaDRM credentials (`Cast.Auth.OK`) even with `setupwraith` disabled, so the wizard is *not* needed for Cast here. Don't re-enable it: with `launcherx` off it can grab Home.
- `Unable to fetch config for app ID YouTube` in logcat refers to the old DIAL app name. Over Cast, YouTube (`233637DE`) and YouTube Music (`2DB7CC49`) report `APP_AVAILABLE`.
- **iPhone can't cast / Google TV app has no D-pad ("Play something from your library")** after switching to the Verizon router (CR1000A): the iPhone joins on 6 GHz, which the TV (5 GHz, Wi-Fi 5) can't use, and device discovery doesn't cross bands. The app then reaches the TV only through the Google account (cloud), so you get playback controls only, and YouTube shows only AirPlay devices. **Fix:** iPhone Settings > Wi-Fi > (i) on `Verizon_Malik` > **Wi-Fi 6E Mode off**, then toggle Wi-Fi. Nothing on the TV needed changing (setupwraith is *not* the cause; enabling it changed nothing).
- Other checks if a phone can't find the TV: iOS Settings > Privacy & Security > Local Network (YouTube, YouTube Music, Google TV), plus any VPN or ad-blocker.
