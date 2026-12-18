#!/bin/zsh
# Sets up a TCL Google TV the way the Living Room TV is configured.
# Usage:  ./setup.sh <TV-IP>      (run from this folder: my-tv/ in the repo)
# On the TV first: Settings > System > About > click "Android TV OS build" 7x,
# then Settings > System > Developer options > USB debugging ON.
# Accept the "Allow debugging?" popup on the TV (tick "Always allow").

set -u
IP=${1:?usage: setup.sh <TV-IP>}
DIR=${0:A:h}
ADB=~/Library/Android/platform-tools/adb
[[ -x $ADB ]] || { mkdir -p ~/Library/Android && curl -sSLo /tmp/pt.zip https://dl.google.com/android/repository/platform-tools-latest-darwin.zip && unzip -qo /tmp/pt.zip -d ~/Library/Android && rm /tmp/pt.zip; }
S(){ $ADB -s $IP:5555 shell "$@"; }
G=com.gathin.tvhome
SNOW=com.livingroom.snowfall

$ADB connect $IP:5555
echo "Approve the debugging popup on the TV..."
until [[ $($ADB -s $IP:5555 get-state 2>/dev/null) == device ]]; do sleep 2; done

echo "== Launcher (Gathin, US date format) =="
$ADB -s $IP:5555 install -r "$DIR/gathin-usdate.apk"
S pm grant $G android.permission.ACCESS_FINE_LOCATION
S pm grant $G android.permission.ACCESS_COARSE_LOCATION
S pm grant $G android.permission.READ_TV_LISTINGS
S cmd appops set $G ACCESS_RESTRICTED_SETTINGS allow
# TCL blocks sideloaded services from starting unless they may auto-start; save it so it survives reboots
S "cmd appops set $G AUTO_START allow; appops write-settings" >/dev/null 2>&1
S settings put secure enabled_accessibility_services $G/.InputKeyService:$G/.HomeKeyService
S settings put secure accessibility_enabled 1
S cmd role add-role-holder android.app.role.HOME $G 0
S cmd package set-home-activity $G/.MainActivity

echo "== Winter theme (snowflake wallpaper on Home) =="
U=content://$G.theme; T=/data/local/tmp/cyt
$ADB -s $IP:5555 push "$DIR/theme-winter/config.json" $T-config.json >/dev/null
$ADB -s $IP:5555 push "$DIR/theme-winter/wallpaper.jpg" $T-wallpaper.jpg >/dev/null
S "printf '%s' $(date +%s)winter > $T-rev; content write --uri $U/config.json < $T-config.json; content write --uri $U/wallpaper.jpg < $T-wallpaper.jpg; content write --uri $U/theme_revision < $T-rev; rm -f $T-*"
# restart Home so it reads the theme; a force stop drops the remote helpers, so put them back
S "am force-stop $G; settings put secure enabled_accessibility_services ''; settings put secure enabled_accessibility_services $G/.InputKeyService:$G/.HomeKeyService; settings put secure accessibility_enabled 1; input keyevent KEYCODE_HOME"

echo "== Screensaver: Snowfall (falling snow + clock) =="
$ADB -s $IP:5555 install -r "$DIR/snowfall-screensaver/snowfall.apk"
S "cmd appops set $SNOW AUTO_START allow; cmd appops set $SNOW ASSOC_START allow; appops write-settings" >/dev/null 2>&1
S settings put secure screensaver_enabled 1
S settings put secure screensaver_components $SNOW/.SnowDream
S settings put secure screensaver_default_component $SNOW/.SnowDream
# (Gathin's own clock instead: screensaver_components com.gathin.tvhome/.ClockDream)

echo "== Faster animations =="
for k in window_animation_scale transition_animation_scale animator_duration_scale; do S settings put global $k 0.5; done

echo "== Debloat (disable) =="
for p in android.autoinstalls.config.google.gtvpai com.android.tv.feedbackconsent \
  com.google.android.feedback com.google.android.marvin.talkback \
  com.google.android.onetimeinitializer com.google.android.partnersetup com.google.android.play.games \
  com.google.android.syncadapters.calendar com.google.android.tungsten.setupwraith \
  com.tcl.browser com.tcl.channelplus com.tcl.esticker com.tcl.exhibit com.tcl.hearaid com.tcl.hotelmenu \
  com.tcl.interactive com.tcl.logkit com.tcl.messagebox com.tcl.ocean.instructions com.tcl.partnercustomizer \
  com.tcl.smartalexa com.tcl.smartlink.core com.tcl.t_solo com.tcl.ttvs com.tcl.tv.plus \
  com.tcl.tv.tclhome_passive com.tcl.ui_mediaCenter com.tcl.UpdatePeripheral com.tcl.usercenter; do
  S pm disable-user --user 0 $p >/dev/null 2>&1 && echo "disabled $p"
done
echo "== Remove junk =="
for p in com.google.android.apps.tv.dreamx com.google.android.videos com.fox.foxone tv.twitch.android.app; do
  S pm uninstall --user 0 $p >/dev/null 2>&1 && echo "removed $p"
done

echo "== Keep Cast, phone remote and Hey Google working (never debloat these) =="
# launcherx (Google TV Home) stays ON: the Assistant, "Hey Google" and Accounts & profiles live in it.
# The winter theme's stock_home_redirect + HomeKeyService send its home screen straight back to Gathin.
S pm enable --user 0 com.google.android.apps.tv.launcherx >/dev/null
S pm enable --user 0 com.google.android.katniss >/dev/null
S pm enable --user 0 com.google.android.apps.mediashell
S pm enable --user 0 com.google.android.gms >/dev/null
S pm enable --user 0 com.google.android.tv.remote.service >/dev/null

echo "== Rebooting so Cast starts the normal way (needed after re-enabling it) =="
$ADB -s $IP:5555 reboot
cat <<'EOF'

DONE (TV is restarting). Remaining manual steps:

1. Install from Play Store: Apple TV, Paramount+, Disney+, Hulu, NBA, Peacock, HBO Max, discovery+
   (Netflix, YouTube, YouTube Music, Prime Video are preinstalled.)

2. Arrange Gathin (long-press OK on a tile > Move; OK picks up, arrows move, Back places, Back again):

   Dock:  Netflix           | YouTube       | Hulu        | Disney+
   Row 1: Peacock           | YouTube Music | discovery+  | HBO Max
   Row 2: Prime Video       | Paramount+    | Apple TV    | NBA
   Row 3: Google Play Store | Settings

3. Hey Google: Settings > Accounts & profiles > your profile > Google Assistant > "Hey Google" ON.
   Home still lands on Gathin (Google TV flashes for a moment at boot; that's the redirect).

4. iPhone (Verizon router): Settings > Wi-Fi > (i) on the home network > Wi-Fi 6E Mode OFF,
   or YouTube casting and the Google TV app's D-pad remote won't find the TV.

5. Optional: turn USB debugging off again in Developer options.
EOF
