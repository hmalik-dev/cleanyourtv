#!/bin/zsh
# Sets up a TCL Google TV the way the Living Room TV is configured.
# Usage:  ~/Library/Android/tv-setup/setup.sh <TV-IP>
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

$ADB connect $IP:5555
echo "Approve the debugging popup on the TV..."
until [[ $($ADB -s $IP:5555 get-state 2>/dev/null) == device ]]; do sleep 2; done

echo "== Launcher (Gathin, US date format) =="
$ADB -s $IP:5555 install -r "$DIR/gathin-usdate.apk"
S pm grant $G android.permission.ACCESS_FINE_LOCATION
S pm grant $G android.permission.ACCESS_COARSE_LOCATION
S pm grant $G android.permission.READ_TV_LISTINGS
S cmd appops set $G ACCESS_RESTRICTED_SETTINGS allow
S settings put secure enabled_accessibility_services $G/.InputKeyService:$G/.HomeKeyService
S settings put secure accessibility_enabled 1
S cmd role add-role-holder android.app.role.HOME $G 0
S cmd package set-home-activity $G/.MainActivity

echo "== Screensaver: Gathin Clock =="
S settings put secure screensaver_enabled 1
S settings put secure screensaver_components $G/.ClockDream
S settings put secure screensaver_default_component $G/.ClockDream

echo "== Faster animations =="
for k in window_animation_scale transition_animation_scale animator_duration_scale; do S settings put global $k 0.5; done

echo "== Debloat (disable) =="
for p in android.autoinstalls.config.google.gtvpai com.android.tv.feedbackconsent \
  com.google.android.apps.tv.launcherx com.google.android.feedback com.google.android.marvin.talkback \
  com.google.android.onetimeinitializer com.google.android.partnersetup com.google.android.play.games \
  com.google.android.syncadapters.calendar com.google.android.tungsten.setupwraith \
  com.tcl.browser com.tcl.channelplus com.tcl.esticker com.tcl.exhibit com.tcl.hearaid com.tcl.hotelmenu \
  com.tcl.interactive com.tcl.logkit com.tcl.messagebox com.tcl.ocean.instructions com.tcl.partnercustomizer \
  com.tcl.smartalexa com.tcl.smartlink.core com.tcl.t_solo com.tcl.ttvs com.tcl.tv.plus \
  com.tcl.tv.tclhome_passive com.tcl.ui_mediaCenter com.tcl.UpdatePeripheral com.tcl.usercenter; do
  S pm disable-user --user 0 $p >/dev/null 2>&1 && echo "disabled $p"
done
echo "== Remove junk =="
for p in com.google.android.apps.tv.dreamx com.google.android.videos com.fox.foxone tv.twitch.android.app \
  com.discovery.discoveryplus.mobile com.discovery.discoveryplus.androidtv; do
  S pm uninstall --user 0 $p >/dev/null 2>&1 && echo "removed $p"
done

echo "== Keep Cast working (never debloat these) =="
S pm enable --user 0 com.google.android.apps.mediashell
S pm enable --user 0 com.google.android.gms >/dev/null

echo "== Rebooting so Cast starts the normal way (needed after re-enabling it) =="
$ADB -s $IP:5555 reboot
cat <<'EOF'

DONE (TV is restarting). Remaining manual steps on the TV:

1. Install from Play Store: Apple TV, Paramount+, Disney+, Hulu, NBA, Peacock, HBO Max
   (Netflix, YouTube, YouTube Music, Prime Video are preinstalled.)

2. Arrange Gathin (long-press OK on a tile > Move / Replace with another app;
   OK picks up, arrows move, Back places, Back again to finish):

   Dock:  Netflix      | YouTube       | Hulu       | Disney+
   Row 1: Peacock      | YouTube Music | HBO Max    | Prime Video
   Row 2: Paramount+   | Apple TV      | NBA        | Google Play Store
   Row 3: Settings

3. Optional: turn USB debugging off again in Developer options.
EOF
