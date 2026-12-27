#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

SDK="${ANDROID_HOME:-${HOME}/Library/Android/sdk}"
BUILD_TOOLS="${ANDROID_BUILD_TOOLS:-$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -n 1)}"
ANDROID_JAR="${ANDROID_JAR:-$(ls "$SDK"/platforms/android-*/android.jar 2>/dev/null | sort -V | tail -n 1)}"
KEYSTORE="${ANDROID_KEYSTORE:-${HOME}/.android/debug.keystore}"

mkdir -p build

echo "==> [1/6] Building Android 9 DEX helpers (oled_power.dex & hide_statusbar.dex)"
rm -rf build/tmp_oled build/tmp_sb
mkdir -p build/tmp_oled build/tmp_sb
javac --release 8 -cp "$ANDROID_JAR" -d build/tmp_oled java/S8OledPower.java
"$BUILD_TOOLS/d8" --min-api 28 --lib "$ANDROID_JAR" --output build/tmp_oled build/tmp_oled/S8OledPower.class
mv build/tmp_oled/classes.dex build/oled_power.dex

javac --release 8 -cp "$ANDROID_JAR" -d build/tmp_sb java/HideStatusBar.java
"$BUILD_TOOLS/d8" --min-api 28 --lib "$ANDROID_JAR" --output build/tmp_sb build/tmp_sb/HideStatusBar.class
mv build/tmp_sb/classes.dex build/hide_statusbar.dex
rm -rf build/tmp_oled build/tmp_sb

echo "==> [2/6] Building freestanding static AArch64 daemons (tv_mouse & fmr_beacon)"
CFLAGS=(
  --target=aarch64-linux-gnu
  -O2 -ffreestanding -fno-builtin -fno-PIC
  -fno-stack-protector -fno-asynchronous-unwind-tables
  -fomit-frame-pointer -mno-outline-atomics
)
clang "${CFLAGS[@]}" -c remote/tv_mouse/tv_mouse.c -o build/tv_mouse.o
python3 remote/tv_mouse/link_aarch64.py build/tv_mouse.o build/tv_mouse
chmod +x build/tv_mouse
rm -f build/tv_mouse.o

clang "${CFLAGS[@]}" -c remote/tv_mouse/fmr_beacon.c -o build/fmr_beacon.o
python3 remote/tv_mouse/link_aarch64.py build/fmr_beacon.o build/fmr_beacon
chmod +x build/fmr_beacon
rm -f build/fmr_beacon.o

sign_apk() {
  local in_apk="$1"
  local out_apk="$2"
  if [ -f "$KEYSTORE" ]; then
    "$BUILD_TOOLS/apksigner" sign --ks "$KEYSTORE" \
      --ks-pass pass:android --key-pass pass:android \
      --out "$out_apk" "$in_apk"
    rm -f "${out_apk}.idsig"
  else
    cp "$in_apk" "$out_apk"
  fi
}

echo "==> [3/6] Building offline TV Remote IR Setup APK (TvRemoteIrSetup_S8.apk)"
rm -rf build/tmp_ir && mkdir -p build/tmp_ir/{res_flat,gen,classes,dex}
"$BUILD_TOOLS/aapt2" compile --dir apps/tv_ir_setup/res -o build/tmp_ir/res_flat
"$BUILD_TOOLS/aapt2" link -I "$ANDROID_JAR" --manifest apps/tv_ir_setup/AndroidManifest.xml \
  --min-sdk-version 28 --target-sdk-version 28 \
  --java build/tmp_ir/gen -o build/tmp_ir/unaligned.apk build/tmp_ir/res_flat/*.flat
javac --release 8 -cp "$ANDROID_JAR" -d build/tmp_ir/classes \
  build/tmp_ir/gen/com/preetknight/tvirsetup/R.java \
  apps/tv_ir_setup/src/com/preetknight/tvirsetup/*.java
"$BUILD_TOOLS/d8" --min-api 28 --lib "$ANDROID_JAR" --output build/tmp_ir/dex \
  $(find build/tmp_ir/classes -name "*.class")
(cd build/tmp_ir/dex && zip -q -u ../unaligned.apk classes.dex)
"$BUILD_TOOLS/zipalign" -f -p 4 build/tmp_ir/unaligned.apk build/tmp_ir/aligned.apk
sign_apk build/tmp_ir/aligned.apk build/TvRemoteIrSetup_S8.apk
rm -rf build/tmp_ir

echo "==> [4/6] Building 60 FPS Galaxy TV Splash & HomeRouter APK (GalaxyTVSplash.apk)"
rm -rf build/tmp_splash && mkdir -p build/tmp_splash/{res_flat,gen,classes,dex}
"$BUILD_TOOLS/aapt2" compile --dir apps/galaxy_tv_splash/res -o build/tmp_splash/res_flat
"$BUILD_TOOLS/aapt2" link -I "$ANDROID_JAR" --manifest apps/galaxy_tv_splash/AndroidManifest.xml \
  -A apps/galaxy_tv_splash/assets -0 wav \
  --min-sdk-version 28 --target-sdk-version 28 \
  --java build/tmp_splash/gen -o build/tmp_splash/unaligned.apk build/tmp_splash/res_flat/*.flat
javac --release 8 -cp "$ANDROID_JAR" -d build/tmp_splash/classes \
  build/tmp_splash/gen/com/preetknight/galaxytvsplash/R.java \
  apps/galaxy_tv_splash/src/com/preetknight/galaxytvsplash/*.java
"$BUILD_TOOLS/d8" --min-api 28 --lib "$ANDROID_JAR" --output build/tmp_splash/dex \
  $(find build/tmp_splash/classes -name "*.class")
(cd build/tmp_splash/dex && zip -q -u ../unaligned.apk classes.dex)
"$BUILD_TOOLS/zipalign" -f -p 4 build/tmp_splash/unaligned.apk build/tmp_splash/aligned.apk
sign_apk build/tmp_splash/aligned.apk build/GalaxyTVSplash.apk
rm -rf build/tmp_splash

echo "==> [5/6] Building Apple TV / Google TV Zoom+Fade RRO (SamsungTVAnimationsOverlay.apk)"
rm -rf build/tmp_rro && mkdir -p build/tmp_rro/flat
"$BUILD_TOOLS/aapt2" compile --dir apps/tv_anim_overlay/res -o build/tmp_rro/flat
"$BUILD_TOOLS/aapt2" link -I "$ANDROID_JAR" --manifest apps/tv_anim_overlay/AndroidManifest.xml \
  -o build/tmp_rro/unsigned.apk build/tmp_rro/flat/*.flat
"$BUILD_TOOLS/zipalign" -f -p 4 build/tmp_rro/unsigned.apk build/tmp_rro/aligned.apk
sign_apk build/tmp_rro/aligned.apk build/SamsungTVAnimationsOverlay.apk
cp build/SamsungTVAnimationsOverlay.apk magisk/s8_tv_box/system/vendor/overlay/SamsungTVAnimationsOverlay.apk
rm -rf build/tmp_rro

echo "==> [6/6] Packaging Magisk Module ZIP (build/s8_tv_box_magisk.zip)"
rm -f build/s8_tv_box_magisk.zip
(cd magisk/s8_tv_box && zip -q -r ../../build/s8_tv_box_magisk.zip .)

echo ""
echo "Build complete in ./build/:"
ls -lh build/oled_power.dex build/hide_statusbar.dex build/tv_mouse build/fmr_beacon \
  build/TvRemoteIrSetup_S8.apk build/GalaxyTVSplash.apk build/SamsungTVAnimationsOverlay.apk \
  build/s8_tv_box_magisk.zip
