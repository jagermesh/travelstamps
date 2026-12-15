#!/bin/zsh
# Pull Documents/review-flags.json (written by the app's reviewer mode) from a connected phone
# into Scripts/admin/imports/review-flags.json. Usage: Scripts/pull_review_flags.sh [device UDID or name]
set -eu
cd "${0:A:h}/.."
DEVICE="${1:-00008130-0012210602D8001C}"
DEST="Scripts/admin/imports/review-flags.json"
mkdir -p "${DEST:h}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
xcrun devicectl device copy from \
  --device "$DEVICE" \
  --domain-type appDataContainer \
  --domain-identifier com.jagermesh.roampass \
  --source Documents/review-flags.json \
  --destination "$DEST"
echo "Copied to $DEST. In the admin tool, open the Flagged tab and press 'Load imports/review-flags.json'."
