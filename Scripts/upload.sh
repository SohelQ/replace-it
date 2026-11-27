#!/bin/bash
# Exports the archive and uploads the build to App Store Connect.
# Prerequisite: an app record for com.jupy.replaceit must already exist in
# App Store Connect (Apple exposes no API to create one).
set -euo pipefail
cd "$(dirname "$0")/.."

PROJECT="Replace It.xcodeproj"
SCHEME="Replace It"
ARCHIVE="build/ReplaceIt.xcarchive"

if [[ ! -d "$ARCHIVE" ]]; then
  echo "Archiving…"
  xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" \
    -allowProvisioningUpdates archive
fi

echo "Uploading to App Store Connect…"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath build/upload \
  -exportOptionsPlist UploadOptions.plist \
  -allowProvisioningUpdates
