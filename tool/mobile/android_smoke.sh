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
# A foreground activity can still be hidden by a system dialog. The launcher
# occasionally stalls on cold emulator boots. Dismiss only its own dialog.
adb shell dumpsys window > "$RUNNER_TEMP/windows.txt"
if grep -E 'mCurrentFocus=.*(Quickstep|com.android.launcher3)' "$RUNNER_TEMP/windows.txt" | grep -Eq 'ANR|isn.t responding|Application Not Responding'; then
  adb shell am force-stop com.android.launcher3
  adb shell am start -W -n "$app/.MainActivity"
  sleep 5
fi
for attempt in {1..12}; do
  adb shell dumpsys window > "$RUNNER_TEMP/windows.txt"
  if grep 'mCurrentFocus=' "$RUNNER_TEMP/windows.txt" | grep -F "$app/" | grep -F ".MainActivity"; then
    adb exec-out screencap -p > android-guest.png
    test -s android-guest.png
    exit 0
  fi
  sleep 2
done
grep 'mCurrentFocus=' "$RUNNER_TEMP/windows.txt" || true
echo 'HugShuffle did not receive the focused window' >&2
exit 1
