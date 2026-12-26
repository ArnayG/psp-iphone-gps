#!/bin/bash
# Build, sign and install Pocket Fix on the iPhone connected by cable.
# Usage: ./install.sh TEAM_ID   (needs: brew install ideviceinstaller)
set -eu
cd "$(dirname "$0")"
team=${1:?Pass your Apple team ID}
# Apple ties an app ID to one team, so make one that is yours.
id="org.pocketfix.$(echo "$team" | tr A-Z a-z)"
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
# Build outside Desktop. Its file metadata makes code signing fail.
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
xcodebuild -quiet -project PocketFix.xcodeproj -scheme PocketFix -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$work/dd" -allowProvisioningUpdates DEVELOPMENT_TEAM="$team" PRODUCT_BUNDLE_IDENTIFIER="$id" build
mkdir "$work/Payload"; cp -R "$work/dd/Build/Products/Release-iphoneos/PocketFix.app" "$work/Payload/"
(cd "$work" && zip -qry PocketFix.ipa Payload)
ideviceinstaller install "$work/PocketFix.ipa"
ideviceinstaller list --user | grep "$id"
