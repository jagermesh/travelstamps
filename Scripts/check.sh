#!/bin/zsh
# Core tests + syntax parse + plist lint. `--build` also builds the app for the iOS Simulator.
set -eu
setopt nullglob
cd "${0:A:h}/.."
python3 Scripts/optimize_art.py
build_root="${TMPDIR:-/tmp}/trailstamp-checks"
mkdir -p "$build_root"
export CLANG_MODULE_CACHE_PATH="$build_root/clang-cache"
export SWIFTPM_MODULECACHE_OVERRIDE="$build_root/swift-cache"
if [[ -d /Applications/Xcode.app ]]; then export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer; fi
frameworks="/Library/Developer/CommandLineTools/Library/Developer/Frameworks"
if [[ "$(xcode-select -p)" == "/Library/Developer/CommandLineTools" && -z "${DEVELOPER_DIR:-}" && -d "$frameworks/Testing.framework" ]]; then
    swift test --disable-xctest --enable-swift-testing --build-system native --disable-sandbox \
        --cache-path "$build_root/cache" --config-path "$build_root/config" \
        --security-path "$build_root/security" --scratch-path "$build_root/build" \
        -Xswiftc -F -Xswiftc "$frameworks" -Xlinker -F -Xlinker "$frameworks" \
        -Xlinker -rpath -Xlinker "$frameworks" "$@"
else
    swift test --scratch-path "$build_root/build" "${@:#--build}"
fi
sources=(Trailstamp/*.swift Trailstamp/Core/*.swift Trailstamp/Store/*.swift Trailstamp/UI/*.swift)
if (( ${#sources} > 0 )); then swiftc -frontend -parse $sources; fi
if [[ -d Trailstamp.xcodeproj ]]; then
    plutil -lint Trailstamp.xcodeproj/project.pbxproj Trailstamp/Resources/PrivacyInfo.xcprivacy Trailstamp/Info.plist Trailstamp/Trailstamp.entitlements
fi
if [[ " $* " == *" --build "* ]]; then
    xcodebuild -project Trailstamp.xcodeproj -scheme Trailstamp -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath "$build_root/derived" CODE_SIGNING_ALLOWED=NO build | tail -20
fi
