#!/usr/bin/env bash
set -euo pipefail
pkg=com.mhmmad.tidyvanta.qa
apk=build/Tidyvanta-test.apk
mkdir -p build
collect() {
  local rc=$?
  trap - EXIT
  set +e
  adb logcat -d -v threadtime > build/android-launch-log.txt
  adb logcat -b crash -d > build/android-crash.txt
  adb shell dumpsys activity exit-info "$pkg" > build/android-exit-info.txt
  adb shell dumpsys activity activities > build/android-activities.txt
  adb shell dumpsys package "$pkg" > build/android-package.txt
  adb exec-out screencap -p > build/android-launch.png
  if (( rc != 0 )); then
    echo "Android smoke test failed (exit $rc)"
    cat build/android-crash.txt
    head -n 100 build/android-exit-info.txt
    grep -Ei 'godot|FATAL EXCEPTION|Fatal signal|dlopen|UnsatisfiedLinkError|INSTALL_FAILED' build/android-launch-log.txt | tail -n 160
  fi
  exit "$rc"
}
trap collect EXIT
adb logcat -c
# Standard full-file package installation avoids IncFS / streaming resource issues.
adb install --no-incremental --no-streaming -r "$apk" 2>&1 | tee build/android-install.txt
grep -Fx 'Success' build/android-install.txt
adb shell pm path "$pkg" | tee -a build/android-install.txt
activity="$(adb shell cmd package resolve-activity --brief "$pkg" | tr -d '\r' | tail -n 1)"
[[ "$activity" == "$pkg/"* ]]
adb shell am start -W -n "$activity" | tee -a build/android-install.txt
grep -F 'Status: ok' build/android-install.txt
# Allow startup, then require the process to remain alive for 30 seconds.
for ((i=0;i<10;i++)); do
  if adb shell pidof "$pkg" >/dev/null 2>&1; then break; fi
  sleep 1
done
for ((i=0;i<6;i++)); do
  sleep 5
  pid="$(adb shell pidof "$pkg" | tr -d '\r')"
  [[ -n "$pid" ]]
  echo "Alive at $(( (i+1)*5 ))s: $pid" | tee -a build/android-install.txt
done
adb shell dumpsys activity activities | grep -E 'mResumedActivity|topResumedActivity' | tee -a build/android-install.txt
grep -F "$pkg/" build/android-install.txt >/dev/null
echo "Exact QA APK installed and remained alive on Android 15 emulator." | tee -a build/android-install.txt
