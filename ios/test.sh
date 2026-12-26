#!/bin/bash
# Check the app's packet and server code on this Mac. No Xcode needed.
set -eu
cd "$(dirname "$0")"; out=$(mktemp -d)
plutil -lint Info.plist PocketFix.xcodeproj/project.pbxproj
swiftc -typecheck -parse-as-library PocketFix/*.swift
swiftc PocketFix/GPSPacket.swift PocketFix/LocationServer.swift PocketFix/WiFiAddress.swift tests/main.swift -o "$out/server"
address=$(ipconfig getifaddr en0 || true)
modes="open strict"
if [ -n "$address" ]; then modes="$modes wifi"; else echo "No Wi-Fi address, so the same Wi-Fi check is skipped"; fi
for mode in $modes; do
  "$out/server" $mode > "$out/$mode.log" & pid=$!
  host=127.0.0.1; [ $mode = wifi ] && host=$address
  python3 tests/client.py $mode $host || { kill $pid; exit 1; }
  kill $pid; wait $pid 2>/dev/null || true
done
grep -q "clients 1" "$out/open.log"; ! grep -q "clients 1" "$out/strict.log"
echo "Failures 0"
