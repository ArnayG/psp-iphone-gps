#!/bin/bash
# Check the app's packet and server code on this Mac. No Xcode needed.
set -eu
cd "$(dirname "$0")"; out=$(mktemp -d)
plutil -lint Info.plist PSPGPS.xcodeproj/project.pbxproj
swiftc -typecheck -parse-as-library PSPGPS/*.swift
swiftc PSPGPS/GPSPacket.swift PSPGPS/LocationServer.swift PSPGPS/WiFiAddress.swift tests/main.swift -o "$out/server"
address=$(ipconfig getifaddr en0 || true)
modes="open strict busy"
if [ -n "$address" ]; then modes="$modes wifi"; else echo "No Wi-Fi address, so the same Wi-Fi check is skipped"; fi
for mode in $modes; do
  if [ $mode = busy ]; then # The client takes the port first.
    python3 tests/client.py busy > "$out/busy.txt" & holder=$!
    until grep -q holding "$out/busy.txt"; do sleep .05; done
    "$out/server" busy > "$out/busy.log" & pid=$!
    wait $holder || { cat "$out/busy.txt" "$out/busy.log"; kill $pid; exit 1; }
    grep PASS "$out/busy.txt"; kill $pid; wait $pid 2>/dev/null || true; continue
  fi
  "$out/server" $mode > "$out/$mode.log" & pid=$!
  host=127.0.0.1; [ $mode = wifi ] && host=$address
  python3 tests/client.py $mode $host || { kill $pid; exit 1; }
  kill $pid; wait $pid 2>/dev/null || true
done
grep -q "clients 1" "$out/open.log"; grep -q "^sent" "$out/open.log"; grep -q failed "$out/busy.log"; ! grep -q "clients 1" "$out/strict.log"
echo "Failures 0"
