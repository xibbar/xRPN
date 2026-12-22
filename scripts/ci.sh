#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
project=(-project xRPN.xcodeproj -scheme MyRPN -derivedDataPath "$PWD/build/DerivedData")

case "${1:-}" in
  test)
    device="${SIMULATOR_UDID:-}"
    if [[ -z "$device" ]]; then
      devices=$(xcrun simctl list devices available -j)
      device=$(python3 scripts/select_simulator.py <<< "$devices")
    fi
    echo "iOS Simulator: $device"
    mkdir -p build
    results=$(mktemp -d "$PWD/build/run.XXXXXXXX")
    xcodebuild "${project[@]}" -configuration Debug \
      -destination "platform=iOS Simulator,id=$device" \
      -resultBundlePath "$results/Tests.xcresult" test
    ;;
  release)
    xcodebuild "${project[@]}" -configuration Release \
      -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
    ;;
  *)
    echo "Usage: $0 {test|release}" >&2
    exit 2
    ;;
esac
