#!/usr/bin/env bash
# Run on the disposable CI emulator, with a fresh guest profile.
set -euo pipefail
app=app.hugshuffle.couples
adb install -t -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -W -n "$app/.MainActivity"
sleep 12
adb shell pidof "$app"
adb shell dumpsys activity activities > "$RUNNER_TEMP/activity.txt"
grep 'mResumedActivity\|topResumedActivity\|ResumedActivity' "$RUNNER_TEMP/activity.txt" | grep -F "$app"
adb exec-out screencap -p > android-guest.png
test -s android-guest.png
