# Garmin 手機自拍遙控

用 Garmin 手錶遙控手機相機拍照，像自拍棒一樣。

## 架構

```
[Garmin 手錶 Connect IQ App]  ──藍牙──▶  [Garmin Connect 手機 App 轉送]  ──▶  [自寫的手機伴隨 App]
   觸發 → 送出「拍照」訊息                                                收到訊息 → 拍照、存到相簿
   ◀── 回傳「已拍攝」→ 手錶震動 ────────────────────────────────────────────
```

- 手錶端用 `Toybox.Communications` 傳訊息給手機；手機端用 Garmin Connect IQ Mobile SDK 接收。
- 不能把手錶模擬成藍牙鍵盤（BLE HID）來按「音量 +」快門，所以一定要寫手機伴隨 App。

## 已確定

- 手機 App 要開在前景（螢幕亮著、畫面停在 App 上）才能拍照，因為 Android 和 iOS 都不讓背景 App 使用相機。
- 拍照用的是手機 App 自己做的取景畫面，不是系統內建的相機 App。
- 手錶上**不需要**預覽畫面，手錶和手機之間只傳很小的指令。
- 建議在手機上倒數（例如 3、2、1）再拍，可以把藍牙轉送的延遲蓋掉。

## 還沒決定

- 手機平台：Android（Kotlin + CameraX）還是 iPhone（Swift + AVFoundation）
- 手錶觸發方式：按鈕、甩手腕，或兩種都要
