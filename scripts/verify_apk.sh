#!/usr/bin/env bash
# Check the artifact itself. Requires the Android SDK and Python 3.
set -euo pipefail
apk="${1:-build/The-Endless-Keep.apk}"
sdk="${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
tools="$sdk/build-tools/${ANDROID_BUILD_TOOLS:-36.1.0}"
"$tools/apksigner" verify --verbose --print-certs "$apk"
"$tools/zipalign" -c -P 16 4 "$apk"
"$sdk/cmdline-tools/latest/bin/apkanalyzer" manifest print "$apk" | python3 -c '
import sys
import xml.etree.ElementTree as ET
import zipfile

def require(value, detail):
    if not value:
        raise SystemExit(detail)

root = ET.parse(sys.stdin).getroot()
ns = "{http://schemas.android.com/apk/res/android}"
package = "com.narmanb.endlesskeep"
require(root.get("package") == package, "Unexpected package")
authorities = [p.get(ns + "authorities") for p in root.findall("application/provider")]
for suffix in (".fileprovider", ".androidx-startup"):
    require(authorities.count(package + suffix) == 1, f"Invalid providers: {authorities}")
require(len(set(authorities)) == len(authorities), "Duplicate Android provider")
require(not any(p.get(ns + "name") == "android.permission.INTERNET" for p in root.findall("uses-permission")), "Unexpected network permission")
require(any(c.get(ns + "name") == "android.intent.category.LAUNCHER" for c in root.iter("category")), "Missing launcher")
with zipfile.ZipFile(sys.argv[1]) as apk:
    require(apk.testzip() is None, "Corrupt APK")
    for path in ("assets/project.binary", "assets/game/keep.gdc", "lib/arm64-v8a/libgodot_android.so", "lib/armeabi-v7a/libgodot_android.so"):
        require(apk.getinfo(path).file_size, f"Empty asset {path}")
print("Verified", package, root.get(ns + "versionName"), authorities)
' "$apk"
