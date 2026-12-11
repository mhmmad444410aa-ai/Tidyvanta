#!/usr/bin/env bash
set -euo pipefail
pkg=com.mhmmad.tidyvanta.qa
apk=build/Tidyvanta-test.apk
adb logcat -c
adb install -r "$apk" 2>&1 | tee build/android-install.txt
grep -Fx 'Success' build/android-install.txt
adb shell pm path "$pkg" | tee -a build/android-install.txt
activity="$(adb shell cmd package resolve-activity --brief "$pkg" | tr -d '\r' | tail -n 1)"
[[ "$activity" == "$pkg/"* ]]
adb shell am start -W -n "$activity" | tee -a build/android-install.txt
grep -F 'Status: ok' build/android-install.txt
sleep 20
adb shell pidof "$pkg" | tee -a build/android-install.txt
adb logcat -d -t 3000 > build/android-launch-log.txt
adb exec-out screencap -p > build/android-launch.png
echo "Exact QA APK installed and process alive on Android 15 emulator." | tee -a build/android-install.txt
