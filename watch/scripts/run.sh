#!/usr/bin/env bash
# 編譯並在模擬器執行
source "$(dirname "$0")/env.sh"
"$ROOT/scripts/build.sh"
ensure_simulator
"$SDK_BIN/monkeydo.bat" "$(win "$ROOT/bin/selfie.prg")" "$DEVICE"
