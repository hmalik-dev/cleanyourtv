# My TV: Living Room TV (TCL Smart TV Pro, Google TV 14)

My personal setup on top of CleanYourTV. Everything needed to put the TV back the way I like it.

| | |
| --- | --- |
| Model | TCL Smart TV Pro (G08, MediaTek MT9689), `tcl9618-user 14 UTT2.250416.001 AU14` |
| RAM | 2.4 GB |
| Launcher | Gathin TV Home 3.3 (`com.gathin.tvhome`), patched for US date format |
| Cast name | Living Room TV |

## Quick start (new or reset TV, about 10 minutes)

Needs only a Mac on the same Wi-Fi. Nothing to install: the script fetches Google's `adb` itself.

1. **Get this folder:** on GitHub, Code > Download ZIP, unzip, and open the `my-tv` folder. (Or `git clone https://github.com/hmalik-dev/cleanyourtv`.)
2. **On the TV:** Settings > System > About > click "Android TV OS build" 7x. Then Settings > System > Developer options > **USB debugging ON**. Note the TV's IP address under Settings > Network & Internet > your Wi-Fi.
3. **On the Mac:** open Terminal, `cd` into the `my-tv` folder, and run:
   ```sh
   zsh setup.sh 192.168.1.6      # your TV's IP
   ```
   Accept the "Allow USB debugging?" popup on the TV (tick "Always allow"). The script installs the launcher (US date), the winter theme and the Snowfall screensaver, sets TCL's permissions, debloats, keeps Cast safe, and reboots.
   Use `zsh setup.sh`, not `./setup.sh`: GitHub's web upload drops the run permission.
4. **Play Store:** install Apple TV, Paramount+, Disney+, Hulu, NBA, Peacock, HBO Max and discovery+.
5. **Arrange the tiles** as in [App order](#app-order) below. Gathin can't import or export a layout, so this step is by hand.
6. **iPhone:** Settings > Wi-Fi > (i) on the home network > **Wi-Fi 6E Mode off**, or casting and the Google TV app's remote won't find the TV (see Notes).
7. **When done:** Developer options > USB debugging **OFF**.

If macOS says "No route to host": System Settings > Privacy & Security > Local Network > allow Terminal, then reopen it.

## Launcher (Gathin) customisations

- **US date format:** Home reads `MONDAY NOVEMBER 30` instead of `MONDAY 30 NOVEMBER`. Patched in `resources.arsc`: string `EEEE d MMMM` -> `EEEE MMMM d`, then re-signed.
  - `gathin-usdate.apk` is that patched build. It is signed with my own key, which is **not** in this repo (kept offline on my Mac).
  - Reinstalling Gathin with a *different* key wipes its layout. For a newer Gathin, re-patch the same string and sign with the same key.

#### Patching a newer Gathin version for the US date

Get the new APK (upstream `launcher/` build or release), then on a Mac with Android build-tools (see `snowfall-screensaver/build.sh` for a temporary toolchain):

```sh
cp new-gathin.apk g.apk && unzip -o -q g.apk resources.arsc
# same-length swap, so byte offsets don't move; covers UTF-8 and UTF-16 string pools
perl -pi -e 's/EEEE d MMMM/EEEE MMMM d/g; s/E\0E\0E\0E\0 \0d\0 \0M\0M\0M\0M\0/E\0E\0E\0E\0 \0M\0M\0M\0M\0 \0d\0/g' resources.arsc
zip -d g.apk 'META-INF/*' >/dev/null; zip -0 -q g.apk resources.arsc     # arsc must stay uncompressed
zipalign -p -f 4 g.apk ga.apk
apksigner sign --ks gathin-key.jks --out gathin-usdate.apk ga.apk           # MUST be the same key
adb install -r gathin-usdate.apk
```

`gathin-key.jks` and its password are kept offline (Mac: `~/Library/Android/tv-setup/`, password in my password manager). If the key is ever lost, install with any key after an `adb uninstall com.gathin.tvhome`, then re-arrange the tiles once.
- Remote helpers enabled: `InputKeyService` + `HomeKeyService` (Input and Home buttons). `HomeKeyService` also does the Google TV Home redirect (see [Hey Google](#hey-google-keep-google-tv-home-on)).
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

- `config.json`: `wallpaper`, `wallpaper_true_color` (fine with 2.4 GB RAM), `clock_wallpaper`, `clock_wallpaper_dim: 30`, and `stock_home_redirect: com.google.android.apps.tv.launcherx` (keeps Hey Google working, see below), and `home_long_press_home: true` (the Home button opens Gathin directly, so Google TV never flickers on a Home press)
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

Rebuild after editing the source: `zsh snowfall-screensaver/build.sh`. It downloads a temporary JDK and Android build-tools, builds and signs `snowfall.apk`, then deletes the toolchain. Each build uses a fresh key, so on the TV `adb uninstall com.livingroom.snowfall` first (it has no data), then install and re-run the three commands above.

Tweaks live in `SnowView.java`: `DOTS` (flake count), `FRAME_MS` (33 = 30 fps), the colours in `onSizeChanged`, and the clock position in `updateClock`.

## Hey Google: keep Google TV Home on

**Why it broke:** the original setup disabled Google TV Home (`com.google.android.apps.tv.launcherx`) so Gathin could be Home. On Google TV the Assistant depends on that app: the Accounts & profiles page and the "Hey Google" switch inside it are drawn by it, and the Assistant asks it which profile/mode is active before listening. With it off, the profile page opens empty, the Google Assistant setting disappears and Hey Google stops answering. Nothing voice-related was disabled directly. (Same finding in the repo's `docs/TROUBLESHOOTING.md`, "Accounts & profiles is empty" and "not available in this profile yet", and `examples/tcl-g08-us-google-tv`.)

**The setup now:** Google TV Home stays **enabled**. Android still treats it as Home, but the winter theme's `stock_home_redirect` makes Gathin's `HomeKeyService` send its home screen straight back to Gathin, so Home and power-on land on Gathin with my look. Google TV flashes for a moment at boot; that's normal. The theme's `home_long_press_home` makes the Home helper catch the Home button itself and open Gathin directly, so a Home press never shows Google TV (without it, Android opens Google TV first and the redirect follows a split second later: the flicker). If the Home button ever does nothing, check `HomeKeyService` is still in `enabled_accessibility_services`.

**Apply it to the TV as it is now** (no full re-setup; Mac on the same Wi-Fi, USB debugging on):

```sh
cd my-tv; ADB=~/Library/Android/platform-tools/adb; T=<TV-IP>:5555; G=com.gathin.tvhome
$ADB connect $T
# 1. push the winter theme (now with the redirect), same as setup.sh does
$ADB -s $T push theme-winter/config.json /data/local/tmp/cyt-config.json
$ADB -s $T push theme-winter/wallpaper.jpg /data/local/tmp/cyt-wallpaper.jpg
$ADB -s $T shell "printf '%s' $(date +%s)winter > /data/local/tmp/cyt-rev; U=content://$G.theme; content write --uri \$U/config.json < /data/local/tmp/cyt-config.json; content write --uri \$U/wallpaper.jpg < /data/local/tmp/cyt-wallpaper.jpg; content write --uri \$U/theme_revision < /data/local/tmp/cyt-rev; rm -f /data/local/tmp/cyt-*"
# 2. then switch Google TV Home and the Assistant on
$ADB -s $T shell 'pm enable --user 0 com.google.android.apps.tv.launcherx; pm enable --user 0 com.google.android.katniss'
$ADB -s $T shell settings get secure enabled_accessibility_services   # must list .HomeKeyService
$ADB -s $T reboot
```

The order matters: push the theme (redirect) **before** enabling Google TV Home, or Google TV's look takes over until the redirect is there. If `HomeKeyService` isn't listed, re-run the two `settings put secure ...` accessibility lines from `setup.sh`.

Then on the TV: Settings > Accounts & profiles > your profile > **Google Assistant** > **"Hey Google" on**. Check: Home button lands on Gathin, the mic answers, "Hey Google" answers, YouTube on the phone still lists Living Room TV.

**Don't do it with the remote alone.** Enabling Google TV Home in Settings > Apps without the redirect in place makes Google TV's look take over (everything else stays). If that happens: Settings > Apps > See all apps > Show system apps > Google TV Home > Disable, then press Home (pick "Home" > Always if asked). That brings Gathin back, but loses Hey Google again until the steps above are done.

**Possible side effects of Google TV Home being on** (seen on other sets in the repo, not yet on mine):

- Netflix / YouTube / Prime buttons on the remote do nothing: `adb shell appops set com.google.android.apps.tv.launcherx SYSTEM_ALERT_WINDOW allow` (undo: `... default`). A TCL G08 US set didn't need it; a Philips did.
- A chooser between "Home" and "Google TV Home" appears for an all-apps button: pick Home > Always once.
- Snowfall stops being the screensaver: re-run the three Snowfall commands above.

**If the redirect ever doesn't work** on `gathin-usdate.apk` (it is Gathin 3.3; its code does contain `stock_home_redirect`, but newer builds also fixed a case where Google TV re-opens its home over the redirect): re-patch a current Gathin build with the US-date recipe above and reinstall with the same key; then push the theme again.

## Debloat

`setup.sh` disables TCL extras (ACR/ttvs, logkit, browser, channel plus, messagebox, usercenter, etc.), Google feedback, play games, calendar sync and the setup wizard (`setupwraith`). It no longer disables the stock launcher (`launcherx`): see [Hey Google](#hey-google-keep-google-tv-home-on). It removes Play Movies, the ambient screensaver, Fox One and Twitch. (discovery+ is kept: it is on Home.)

**Never disable** `com.google.android.apps.mediashell` (Cast), `com.google.android.gms`, `com.google.android.tv.remote.service` (phone remote and the remote's mic), `com.google.android.katniss` (voice), `com.google.android.apps.tv.launcherx` (Google TV Home: Hey Google and profiles), and `com.google.android.speech.pumpkin` / `com.tcl.micmanager` if present (the hands-free listener and TCL's mic manager).

## Undo (back to stock Google TV)

```sh
ADB=~/Library/Android/platform-tools/adb; T=<TV-IP>:5555
$ADB connect $T
# launcherx is already enabled with the current setup; enable it first anyway, ALWAYS before setupwraith
$ADB -s $T shell 'pm enable --user 0 com.google.android.apps.tv.launcherx; pm enable --user 0 com.google.android.tungsten.setupwraith'
$ADB -s $T shell 'cmd package set-home-activity --user 0 com.google.android.apps.tv.launcherx/.home.HomeActivity'
```

For Google's ambient screensaver again, reinstall it (`pm install-existing com.google.android.apps.tv.dreamx`) and pick it under Settings > System > Ambient mode / Screen saver.

Re-enable anything else from the Debloat list with `pm enable --user 0 <package>`, or use the repo's `tools/restore.sh`. Removed apps come back from the Play Store.

To stop the redirect (Google TV's own home as Home), push the theme without `stock_home_redirect`, or `tools/theme.sh --reset`.

Switch from Snowfall to Gathin's clock: `settings put secure screensaver_components com.gathin.tvhome/.ClockDream`. Remove the winter theme: `TV_HOST=<ip> tools/theme.sh --reset`.

## Notes / lessons

- Hey Google and Accounts & profiles need Google TV Home (`launcherx`) enabled; keep it on and let the theme's redirect handle Home (see above).
- After re-enabling Cast (`mediashell`), **reboot**. Starting it by hand leaves Cast half-running.
- On this TV, Cast authenticates with its built-in MediaDRM credentials (`Cast.Auth.OK`) even with `setupwraith` disabled, so the wizard is *not* needed for Cast here. Don't re-enable it: with `launcherx` off it can grab Home.
- `Unable to fetch config for app ID YouTube` in logcat refers to the old DIAL app name. Over Cast, YouTube (`233637DE`) and YouTube Music (`2DB7CC49`) report `APP_AVAILABLE`.
- **iPhone can't cast / Google TV app has no D-pad ("Play something from your library")** after switching to the Verizon router (CR1000A): the iPhone joins on 6 GHz, which the TV (5 GHz, Wi-Fi 5) can't use, and device discovery doesn't cross bands. The app then reaches the TV only through the Google account (cloud), so you get playback controls only, and YouTube shows only AirPlay devices. **Fix:** iPhone Settings > Wi-Fi > (i) on `Verizon_Malik` > **Wi-Fi 6E Mode off**, then toggle Wi-Fi. Nothing on the TV needed changing (setupwraith is *not* the cause; enabling it changed nothing).
- Other checks if a phone can't find the TV: iOS Settings > Privacy & Security > Local Network (YouTube, YouTube Music, Google TV), plus any VPN or ad-blocker.
