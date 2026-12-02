#!/usr/bin/env bash
# 建置/測試腳本共用設定
set -euo pipefail

DEVICE="${DEVICE:-instinctcrossoveramoled}"   # 模擬器預設裝置：Instinct Crossover AMOLED

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_HOME="$(ls -d "$(cygpath -u "$APPDATA")"/Garmin/ConnectIQ/Sdks/connectiq-sdk-win-*/ | sort -V | tail -1)"
SDK_BIN="${SDK_HOME%/}/bin"
DEV_KEY="$HOME/.garmin/developer_key.der"

# 剛裝好 JDK 時，已開著的終端機 PATH 還沒更新，自動補上
if ! command -v java >/dev/null 2>&1; then
    JDK_BIN="$(ls -d "/c/Program Files/Eclipse Adoptium"/jdk-*/bin 2>/dev/null | sort -V | tail -1)"
    if [ -n "$JDK_BIN" ]; then
        export PATH="$JDK_BIN:$PATH"
    fi
fi

# monkeyc 是 Java 程式，只看得懂 Windows 路徑
win() { cygpath -w "$1"; }

ensure_simulator() {
    if ! tasklist | grep -qi "simulator.exe"; then
        "$SDK_BIN/connectiq.bat" >/dev/null 2>&1 &
        sleep 6
    fi
}
