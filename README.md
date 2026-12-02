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
- 手機平台：**iPhone**（Swift + AVFoundation，搭配 Connect IQ Mobile SDK for iOS）。
- 手錶觸發方式：**按實體按鈕**（不做甩手腕）。
- 手錶型號：**Instinct Crossover AMOLED（軍事戰術版）**
  - SDK 裝置 ID：`instinctcrossoveramoled`，Connect IQ API 6.0，圓形 390×390 AMOLED 螢幕。
  - 沒有觸控螢幕，只能用 5 個按鍵操作：START（右上）、BACK（右下）、UP、DOWN，以及長按 UP 開選單。
  - 可以裝 watch app（手錶 App），記憶體上限 768 KB，這個專案用不到那麼多。
- 開發環境沒有 Mac，所以 iPhone App 的編譯和安裝方式如下：
  - 用 **GitHub Actions 的 macOS 機器**在雲端編譯，產生沒有簽名的 `.ipa` 安裝檔。
  - 在 Windows 上用 **Sideloadly 搭配免費 Apple ID** 簽名，再用 USB 裝到 iPhone。
  - 用免費 Apple ID 安裝的 App 每 7 天會失效，要重新安裝。iPhone 也要先打開「開發者模式」。
  - 跟 Garmin Connect 配對要用 URL scheme 的方式，不要用 Associated Domains，因為免費 Apple ID 開不了 Associated Domains 權限。
