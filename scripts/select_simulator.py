"""Select an available iPhone from the newest installed iOS test runtime."""
import json
import re
import sys

candidates = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    match = re.fullmatch(r"com\.apple\.CoreSimulator\.SimRuntime\.iOS-(\d+(?:-\d+)*)", runtime)
    if not match:
        continue
    version = tuple(map(int, match[1].split("-")))
    if version[0] < 17:
        continue
    for device in devices:
        if device["isAvailable"] and device["deviceTypeIdentifier"].endswith(".iPhone-17"):
            priority = 2
        elif device["isAvailable"] and ".iPhone-" in device["deviceTypeIdentifier"]:
            priority = 1
        else:
            continue
        candidates.append((version, priority, device["udid"]))

if not candidates:
    sys.exit("No available iPhone simulator for iOS 17+. Check Xcode Settings > Components.")
print(max(candidates)[-1])
