#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
out="${1:-build}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
mkdir -p "$out/windows"

"${GODOT_BIN:-godot}" --headless --path . --editor --import
# Install the matching Android source template once. Never replace a local build.
template_args=()
if [[ ! -d android/build ]]; then
    template_args+=(--install-android-build-template)
fi
"${GODOT_BIN:-godot}" --headless --path . "${template_args[@]}" --export-debug Android "$out/The-Endless-Keep.apk"
"${GODOT_BIN:-godot}" --headless --path . --export-release "Windows Desktop" "$out/windows/The-Endless-Keep.exe"
test -s "$out/The-Endless-Keep.apk"
test -s "$out/windows/The-Endless-Keep.exe"
test -s "$out/windows/The-Endless-Keep.pck"
