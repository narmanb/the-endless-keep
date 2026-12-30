#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
out="${1:-build}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
mkdir -p "$out/windows"

"${GODOT_BIN:-godot}" --headless --path . --editor --import
"${GODOT_BIN:-godot}" --headless --path . --export-debug Android "$out/The-Endless-Keep.apk"
"${GODOT_BIN:-godot}" --headless --path . --export-release "Windows Desktop" "$out/windows/The-Endless-Keep.exe"
test -s "$out/The-Endless-Keep.apk"
test -s "$out/windows/The-Endless-Keep.exe"
test -s "$out/windows/The-Endless-Keep.pck"
