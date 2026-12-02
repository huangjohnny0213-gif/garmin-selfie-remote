#!/usr/bin/env bash
# 編譯單元測試版並在模擬器執行全部 (:test)；可傳入測試名稱只跑單一測試
source "$(dirname "$0")/env.sh"
mkdir -p "$ROOT/bin"
"$SDK_BIN/monkeyc.bat" -f "$(win "$ROOT/monkey.jungle")" -d "$DEVICE" \
    -o "$(win "$ROOT/bin/test.prg")" -y "$(win "$DEV_KEY")" --unit-test
ensure_simulator
# Windows 版 monkeydo.bat 只認 /t；關掉 Git Bash 的路徑轉換，避免 /t 被改寫成路徑
OUT="$(mktemp)"
MSYS_NO_PATHCONV=1 "$SDK_BIN/monkeydo.bat" "$(win "$ROOT/bin/test.prg")" "$DEVICE" /t "$@" | tee "$OUT"
# monkeydo 在測試失敗時也回傳 0，所以依輸出的總結行判斷成敗
if grep -q '^PASSED (' "$OUT"; then
    rm -f "$OUT"
    exit 0
fi
rm -f "$OUT"
exit 1
