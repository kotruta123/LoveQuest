#!/usr/bin/env bash
# Boot an available iPhone in the runner's simulator set.
set -euo pipefail
device=$(xcrun simctl list devices available -j | python3 -c '
import sys, json
devices = json.load(sys.stdin)["devices"]
options = [d for runtime, group in devices.items() if ".iOS-" in runtime
           for d in group if d["name"].startswith("iPhone")]
phone = next((d for d in options if d["name"] in ("iPhone 16", "iPhone 17")), None)
print((phone or options[0])["udid"])
')
xcrun simctl bootstatus "$device" -b
trap 'xcrun simctl shutdown "$device" || true' EXIT
xcrun simctl install "$device" build/ios/iphonesimulator/Runner.app
app=app.hugshuffle.couples
xcrun simctl launch "$device" "$app"
sleep 10
xcrun simctl spawn "$device" launchctl list | grep -F "$app" | grep -E '^[0-9]+[[:space:]]'
xcrun simctl io "$device" screenshot ios-guest.png
test -s ios-guest.png
