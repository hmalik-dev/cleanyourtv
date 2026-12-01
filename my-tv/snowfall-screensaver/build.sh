#!/bin/zsh
# Rebuilds snowfall.apk from the source in this folder. Run on a Mac: zsh build.sh
# Downloads a temporary JDK 17 + Android build-tools 34 + platform 34 (~600 MB) into a temp folder,
# builds, signs with a throwaway key, then deletes the toolchain. Same steps that built the shipped APK.
# The key isn't kept, so to update the TV: adb uninstall com.livingroom.snowfall, then install (no data is lost).
set -eu
HERE=${0:A:h}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
ARCH=$([[ $(uname -m) == arm64 ]] && echo aarch64 || echo x64)
echo "Downloading toolchain to $W ..."
curl -sSL -o $W/jdk.tgz "https://api.adoptium.net/v3/binary/latest/17/ga/mac/$ARCH/jdk/hotspot/normal/eclipse" &
curl -sSL -o $W/bt.zip https://dl.google.com/android/repository/build-tools_r34-macosx.zip &
curl -sSL -o $W/plat.zip https://dl.google.com/android/repository/platform-34-ext7_r02.zip &
wait
(cd $W && tar xzf jdk.tgz && unzip -q bt.zip && unzip -q plat.zip)
export JAVA_HOME=$(ls -d $W/jdk-17*/Contents/Home) PATH=$(ls -d $W/jdk-17*/Contents/Home)/bin:$PATH
BT=$(dirname $(find $W -maxdepth 2 -name aapt2 | head -1))
AJ=$(find $W -maxdepth 2 -name android.jar | head -1)

mkdir -p $W/out/cls $W/out/dex
$BT/aapt2 link --manifest $HERE/AndroidManifest.xml -I $AJ --min-sdk-version 26 --target-sdk-version 34 -o $W/out/u.apk
javac -nowarn -Xlint:-options -source 8 -target 8 -bootclasspath $AJ -d $W/out/cls $HERE/SnowDream.java $HERE/SnowView.java
$BT/d8 --release --min-api 26 --lib $AJ --output $W/out/dex $(find $W/out/cls -name '*.class')
(cd $W/out/dex && zip -q ../u.apk classes.dex)
$BT/zipalign -f 4 $W/out/u.apk $W/out/a.apk
keytool -genkeypair -keystore $W/k.jks -storepass snowfall -keypass snowfall -alias s -keyalg RSA -keysize 2048 \
  -validity 10000 -dname CN=Snowfall >/dev/null 2>&1
$BT/apksigner sign --ks $W/k.jks --ks-pass pass:snowfall --out $HERE/snowfall.apk $W/out/a.apk
$BT/apksigner verify $HERE/snowfall.apk && echo "Built $HERE/snowfall.apk"
