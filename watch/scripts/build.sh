#!/usr/bin/env bash
# 編譯除錯版到 watch/bin/selfie.prg
source "$(dirname "$0")/env.sh"
mkdir -p "$ROOT/bin"
"$SDK_BIN/monkeyc.bat" -f "$(win "$ROOT/monkey.jungle")" -d "$DEVICE" \
    -o "$(win "$ROOT/bin/selfie.prg")" -y "$(win "$DEV_KEY")" -w "$@"
