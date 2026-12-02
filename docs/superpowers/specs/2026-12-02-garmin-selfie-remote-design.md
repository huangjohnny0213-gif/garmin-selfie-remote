# Garmin 手機自拍遙控：設計文件

日期：2026-12-02
狀態：已過 reviewer 檢查，等使用者確認

## 1. 目的和原因

使用者想用自己戴的 Garmin 手錶遙控 iPhone 拍照，就像藍牙自拍棒的遙控器。
手機立在遠處，用**前鏡頭**拍自己。使用者看著手機螢幕調整位置，再按手錶上的按鈕拍照。

這個 App 只有使用者自己用，不上架 App Store，也不分享給別人。

## 2. 目標、非目標、反目標

**目標**
- 按手錶的 START 鍵，iPhone 先在螢幕上倒數 3 秒，再用前鏡頭拍一張照片，存進相簿。
- 拍完後手錶要震動，讓使用者不用看手機也知道拍好了。
- 手機沒開 App、斷線或拍照失敗時，手錶要明確提示，不能讓使用者以為拍到了。

**非目標**（這一版不做）
- 錄影、連拍、在手錶上預覽畫面。
- 甩手腕觸發。
- 從手錶切換前後鏡頭。手機 App 會留一個切換鏡頭的按鈕，但預設是前鏡頭。
- 手機 App 在背景或鎖定畫面時也能拍照。iOS 不允許，見第 3 節。
- Android 版、上架 App Store、多人使用。

**反目標**（就算程式能跑，以下情況也算失敗）
- 按一次 START 拍了兩張，或按了 START 卻沒有任何反應。
- 手錶顯示「已拍攝」，但照片其實沒有存進相簿。
- 拍照時手機螢幕自動變暗或鎖定，導致 App 被切到背景。

## 3. 限制

| 限制 | 影響 |
|---|---|
| 開發用的是 Windows，沒有 Mac | iPhone App 只能在雲端的 macOS 編譯（見第 4 節），本機沒有 Xcode 可以除錯 |
| 免費 Apple ID 側載 | App 每 7 天要重裝一次；不能用 Associated Domains 等需要付費帳號的權限 |
| iOS 不讓背景 App 用相機 | 手機 App 必須開在前景，而且要讓螢幕保持亮著 |
| 手錶是 Instinct Crossover AMOLED | SDK 裝置 ID `instinctcrossoveramoled`，Connect IQ API 6.0，圓形 390×390，**沒有觸控**，只有按鍵 |
| AMOLED 螢幕 | 畫面用黑底、少量亮色，避免烙印 |
| 訊息要經過 Garmin Connect 手機 App 轉送 | 有延遲（大約 1 秒以內，實際數字要測），要靠手機上的 3 秒倒數把延遲蓋掉 |
| Connect IQ 模擬器連不到 iPhone | 手錶和手機之間的通訊只能用實機測試 |

## 4. 做法比較（使用者選了 A）

| 做法 | 內容 | 優點 | 缺點 |
|---|---|---|---|
| **A. 雲端編譯，再從 Windows 免費側載**（選這個） | GitHub Actions 的 macOS 機器編譯出沒有簽名的 `.ipa`，Windows 上用 Sideloadly 搭配免費 Apple ID 簽名，再用 USB 裝到 iPhone | 免費 | 每 7 天要重裝；要裝非 Microsoft Store 版的 iTunes；iPhone 要開「開發者模式」；沒有 Xcode 除錯 |
| B. 雲端編譯，加入付費開發者計畫，用 TestFlight 安裝 | 同 A，但在雲端簽名並送到 TestFlight | 不用接線，一個版本可以用 90 天，也能分享給別人 | 每年 99 美元 |
| C. 買或借一台 Mac | 用 Xcode 開發 | 能直接除錯，開發最順 | 前期花費最高 |

另外兩種做法沒有列入比較：
- 租雲端 Mac：iPhone 插不上去，最後還是要靠 TestFlight，等於 B 再多付租金。
- Flutter、React Native 這類跨平台框架：Garmin SDK 是原生的，用它們只會多一層轉接。

使用者選 A，因為只有自己用，不想付費。如果之後覺得每 7 天重裝太麻煩，可以換成 B，程式碼不用改，只要改編譯流程。

## 5. 整體架構

```
[手錶 Connect IQ App]                          [iPhone 伴隨 App]
  按 START ──{cmd:"shoot", id}──▶ Garmin Connect ──▶ 收到指令
                                   手機 App 轉送      螢幕倒數 3、2、1
                                                       前鏡頭拍照 → 存相簿
  震動 + ✓  ◀──{evt:"shot", id, ok}────────────────── 回報結果
```

repo 的資料夾結構：
```
watch/                 手錶 App（Monkey C）
ios/                   iPhone App（Swift）
.github/workflows/     雲端編譯流程
docs/                  設計文件、決策紀錄
```

手錶 App 的 UUID 定義在 `watch/manifest.xml`，iPhone App 要用同一個 UUID 才能找到手錶 App。兩邊都要寫註解互相指向，避免只改到一邊。

## 6. 訊息格式

兩邊都用 Dictionary，Connect IQ 和 iOS SDK 都能直接傳送這種格式。

| 方向 | 內容 | 意思 |
|---|---|---|
| 手錶 → 手機 | `{"cmd":"shoot","id":<整數>}` | 請手機拍照。`id` 每按一次加 1 |
| 手機 → 手錶 | `{"evt":"countdown","id":<整數>}` | 手機收到指令，開始倒數 |
| 手機 → 手錶 | `{"evt":"shot","id":<整數>,"ok":true}` | 已拍攝並存進相簿 |
| 手機 → 手錶 | `{"evt":"shot","id":<整數>,"ok":false,"err":"<原因>"}` | 失敗，例如沒有相簿權限、相機被占用 |

規則：
- 手錶把 `id` 計數器存在 `Application.Storage`，App 重開後接著往上加，不會從 1 重來。
- 手機收到的 `id` 如果**跟上一次處理過的一樣**，就忽略，避免同一則訊息重送時拍兩張。這裡刻意不用「`id` 要比上一次大」的規則，因為那樣只要手錶的計數器重來，手機之後收到的指令就會全部被忽略，而且沒有任何提示。手機不需要把上一次的 `id` 存起來，App 重開就重新開始記。
- 手機正在倒數或拍照時又收到指令，就直接忽略，不回應。手錶那邊也會擋住重複按鍵（見第 7 節），這裡是第二道防線。
- 看不懂的訊息兩邊都忽略，只寫進 log。

## 7. 手錶 App

- App 類型：watch app，裝置只支援 `instinctcrossoveramoled`。
- 用 `Communications.transmit` 送訊息，用 `Communications.registerForPhoneAppMessages` 收訊息。

**狀態和畫面**（黑底，中間一個大圓圈加上文字）：

| 狀態 | 畫面 | 震動 |
|---|---|---|
| 待命 | 「START 拍照」 | — |
| 送出中 | 「傳送中…」 | 按下時短震一次 |
| 倒數中（收到 `countdown`） | 「3…」（只是提示，不需要跟手機精準同步） | — |
| 完成（收到 `shot ok`） | 顯示「✓」2 秒後回到待命 | 長震一次 |
| 失敗 | 錯誤訊息，例如「手機沒回應，請打開 App」 | 連續短震兩次 |

**按鍵**：
- START：只有在「待命」狀態才會送出拍照指令，其他狀態都忽略。這樣可以避免按一次拍兩張。
- BACK：離開 App。

**逾時**：送出指令後，如果 5 秒內沒收到 `countdown`，或 15 秒內沒收到 `shot`，就進入「失敗」狀態。
`transmit` 本身失敗（回呼 `onError`）也算失敗。

## 8. iPhone App

- 用 Swift 和 SwiftUI 寫，相機部分用 AVFoundation。Garmin SDK 用 Swift Package `ConnectIQ`（[garmin/connectiq-companion-app-sdk-ios](https://github.com/garmin/connectiq-companion-app-sdk-ios)），要加 `-ObjC` 連結參數。
- **`Info.plist` 要加的設定**：
  - `CFBundleURLTypes`：自訂一個 URL scheme，例如 `garminselfie-xxxx`，讓 Garmin Connect 配對完可以回呼。
  - `LSApplicationQueriesSchemes`：加入 `gcm-ciq`，讓 App 能檢查手機上有沒有裝 Garmin Connect。
  - `CFBundleDisplayName`。
  - 相機權限說明 `NSCameraUsageDescription`。
  - 只寫入相簿的權限說明 `NSPhotoLibraryAddUsageDescription`。
  - 藍牙權限說明：`NSBluetoothAlwaysUsageDescription` 和 `NSBluetoothPeripheralUsageDescription` 都加。Garmin 官方文件和範例 App 用的不一樣，兩個都加最保險。
- **跟手錶配對**：
  - 呼叫 `showConnectIQDeviceSelection`（Swift 名稱是 `showDeviceSelection()`）打開 Garmin Connect，使用者選好手錶後，Garmin Connect 會透過 URL scheme 回到我們的 App。
  - 回到 App 時，在 SwiftUI 的 `onOpenURL` 裡呼叫 `parseDeviceSelectionResponseFromURL:`，取得手錶清單。
  - 手錶清單存起來，下次打開 App 不用重新選。
  - 不使用 Associated Domains，因為免費 Apple ID 開不了這個權限。
- **收訊息**：用 `registerForAppMessages:delegate:`，在 `receivedMessage:fromApp:` 裡處理指令。
- **主畫面**：
  - 全螢幕前鏡頭取景。預覽畫面左右鏡像，存進相簿的照片不鏡像，跟 iOS 內建相機的預設一樣。
  - 收到指令後，畫面中間大字倒數 3、2、1。用前鏡頭時使用者正好看得到螢幕。
  - 右上角放切換前後鏡頭的按鈕，預設前鏡頭。
  - 角落放一個可以收合的 **log 區**，記錄收到和送出的訊息、錯誤、連線狀態。因為沒有 Xcode，這是唯一的除錯方式。
  - App 在前景時設定 `isIdleTimerDisabled = true`，讓螢幕不會自動變暗或鎖定。
- **存照片**：
  - 用 `PHPhotoLibrary` 存進相簿，確定存好之後才回報 `ok:true`。
  - 沒有權限或存檔失敗時回報 `ok:false`，並帶上原因。

## 9. 編譯和安裝

**iPhone App**
- Xcode 專案檔不手寫，改用 XcodeGen 的 `ios/project.yml` 描述，在雲端編譯時才產生 `.xcodeproj`。在 Windows 上手改 `project.pbxproj` 太容易出錯。
- GitHub Actions 用 macOS runner，流程如下：
  1. 產生 Xcode 專案。
  2. 跑單元測試（iOS 模擬器）。
  3. 用 `CODE_SIGNING_ALLOWED=NO` 編譯，不簽名。
  4. 把 `Payload/*.app` 打包成 `.ipa`，上傳成 artifact。
- 在 Windows 上下載 `.ipa`，用 Sideloadly 搭配免費 Apple ID 簽名並安裝。
- 第一次安裝的準備：
  - 安裝非 Microsoft Store 版的 iTunes。
  - iPhone 打開「開發者模式」。這個選項要先嘗試側載一次才會出現。
  - 在 iPhone 的「設定」裡信任這個開發者。

**手錶 App**
- 在 Windows 本機用 Connect IQ SDK（已安裝 9.2.0）的 `monkeyc` 編譯，需要一把開發者金鑰。
- 先在模擬器測畫面和按鍵，再用 USB 把 `.prg` 複製到手錶的 `GARMIN/APPS` 資料夾。

## 10. 分階段

1. **整條流程打通（最小測試版）**：
   - 按手錶 START，iPhone 的 log 區出現「收到 shoot #1」，手機回覆後手錶震動一次。
   - 這一步會確認雲端編譯、側載、Garmin Connect 配對和雙向訊息都沒問題。
   - **如果這一步失敗**，例如免費簽名下 SDK 不能用，就停下來重新評估做法 B。
2. **拍照**：前鏡頭取景、3 秒倒數、拍照並存相簿、回報 `shot`。
3. **完善**：手錶狀態畫面、逾時和錯誤提示、防止重複觸發、切換鏡頭按鈕。

## 11. 測試

- **手錶**：
  - 訊息處理和狀態切換寫成純函式，用 Monkey C 的 `Test` 模組在模擬器跑單元測試。
  - 畫面用模擬器檢查。
- **iPhone**：
  - 訊息解析、`id` 去重複、倒數狀態寫成跟 UI 分開的邏輯，用 XCTest 在雲端的 iOS 模擬器跑。
  - 相機和 Garmin SDK 只能在實機測。
- **實機驗收清單**：
  - 按一次 START 只拍一張。
  - 連續快速按 START 不會拍出多張。
  - 手機 App 沒開時，手錶會提示「手機沒回應」。
  - 照片確實出現在相簿。
  - 拍照過程中手機螢幕不會變暗。

## 12. 交給實作者決定的事

- 手錶畫面的字型、顏色、圓圈大小，只要是黑底、少量亮色就好。
- 震動的長短和強度。
- 手錶清單怎麼存，例如用 `UserDefaults` 搭配 `NSKeyedArchiver`。
- 前鏡頭要不要打開螢幕補光（Retina Flash）。預設關閉。
- Swift 和 Monkey C 程式內部的檔案怎麼切分。

## 13. GitHub repo

- 使用者決定 repo **公開**，這樣 GitHub Actions 的 macOS 編譯時間免費。
- 只要 push 或開 PR 時有改到 `ios/` 或編譯流程設定檔，就自動編譯加測試，另外也可以手動觸發。
- 公開的只有程式碼和沒簽名的 `.ipa`。手錶的開發者金鑰（`.der`）**絕對不能 commit**，要加進 `.gitignore`。
