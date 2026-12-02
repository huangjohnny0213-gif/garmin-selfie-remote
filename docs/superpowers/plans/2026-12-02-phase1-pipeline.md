# 第一階段：手錶 ↔ iPhone 通訊打通 實作計畫

> **給執行計畫的 agent：** 必須搭配子技能 superpowers:subagent-driven-development（建議）或 superpowers:executing-plans，一個 task 一個 task 照順序做。每個步驟用核取方塊（`- [ ]`）追蹤進度。

**目標：** 按手錶 START，iPhone App 的 log 區出現「收到 shoot #N」；手機回覆 `countdown` 後，手錶震動一次。這一步要確認整條流程都能動：雲端編譯 → 用免費 Apple ID 側載 → Garmin Connect 配對 → 雙向訊息。

**架構：**
- 手錶端是 Monkey C 寫的 watch app，判斷邏輯集中在純函式和純類別裡，可以在模擬器跑單元測試。
- iPhone 端是 SwiftUI App。訊息格式和去重複邏輯放在只依賴 Foundation 的本地 Swift package `SelfieCore`，在雲端 macOS 機器上用 `swift test` 測試。
- App 本身用 XcodeGen 產生專案，在 GitHub Actions 上編譯成沒有簽名的 `.ipa`。

**技術：**
- 手錶：Connect IQ SDK 9.2.0（Windows 本機）、Monkey C。
- iPhone：Swift 5.9 以上、SwiftUI、Garmin `ConnectIQ` Swift package、XcodeGen。
- 編譯：GitHub Actions `macos-15`。
- 安裝：Windows 上用 Sideloadly。

**規格：** `docs/superpowers/specs/2026-12-02-garmin-selfie-remote-design.md`。這份計畫只做規格第 10 節的「第 1 階段」。拍照（第 2 階段）和完善（第 3 階段）要等這一階段在實機上驗證通過，再另外寫計畫。原因是第 1 階段的結果可能讓我們改成做法 B。

## 全域限制

這些限制適用於每一個 task，數值照規格抄錄。

- 手錶裝置 ID：`instinctcrossoveramoled`，只支援這一個裝置。手錶沒有觸控，只能用按鍵操作。
- 手錶 App UUID：`5aeb1698-8bcb-495a-84c0-2e71bdeee9a2`。
  - `manifest.xml` 用沒有連字號的寫法：`5aeb16988bcb495a84c02e71bdeee9a2`。
  - iOS 用有連字號的寫法。兩邊都要寫註解，指向對方的檔案。
- iOS URL scheme：`garminselfie-257a68`。
- iOS bundle ID：`com.hmj.garminselfie`。Sideloadly 可能會改寫這個值，不影響功能。
- 訊息格式（規格第 6 節）：
  - 手錶 → 手機：`{"cmd":"shoot","id":<Int>}`。
  - 手機 → 手錶：`{"evt":"countdown","id":<Int>}`，第 1 階段只回這一種。`shot` 要到第 2 階段真的拍照時才回。
  - 看不懂的訊息兩邊都忽略，只寫進 log。
- 去重複：
  - 手錶把 `id` 計數器存進 `Application.Storage`，鍵名 `"nextId"`。
  - 手機只忽略「跟上一次處理過的 `id` 一樣」的指令，上一次的 `id` 只放在記憶體裡。
- 手錶畫面：黑底、少量亮色（AMOLED 防烙印）。
- iOS 只用 URL scheme 跟 Garmin Connect 配對，**不使用 Associated Domains**。
- repo 是公開的：`*.der` 和 `*.pem` 不能 commit。開發者金鑰放在 `~/.garmin/developer_key.der`，本機已經有。

## 重點檢查項目

使用者最可能遇到、但規格沒有明講的五種情況，依可能性排序：

1. **手錶 App 重開以後再按 START**：手機要照常處理，`id` 不能從 1 重來。由 Task 2 的 `testCounterResumesFromStored`、Task 4 的 `testAcceptsLowerIdAfterDifferent` 測試。
2. **快速連按 START**：只送出一則訊息，送出中再按要忽略。由 Task 2 的 `testPressWhileSendingIgnored` 測試。
3. **手機沒開 App 或沒有回應**：手錶 5 秒後顯示失敗，並震動兩下，不能一直停在「傳送中」。由 Task 2 的 `testTimeoutFails` 測試。
4. **晚到或 `id` 不對的回覆**（例如上一次按鍵的 `countdown` 遲到）：不能把目前這次判成成功。由 Task 2 的 `testMismatchedIdIgnored` 測試。
5. **格式不對的訊息**（不是 Dictionary、少了 `id`、`id` 是字串）：兩邊都忽略，不能當掉。由 Task 2 的 `testParseEventRejectsMalformed`、Task 4 的 `testParseRejectsMalformed` 測試。

---

### Task 1：repo 基本設定和手錶專案骨架

**檔案：**
- 新增：`.gitignore`，內容照抄 `C:\Users\huang\garmin-jiaobei\.gitignore`，再加上 `ios/build/`、`*.ipa`、`ios/*.xcodeproj/`。
- 新增：`watch/manifest.xml`
  - `type="watch-app"`，`entry="SelfieApp"`，`minApiLevel="5.0.0"`。
  - product 只有 `instinctcrossoveramoled`。
  - permission 只有 `Communications`。
  - 語言是 `eng`、`zht`。
- 新增：`watch/monkey.jungle`，設定 `base.sourcePath = source;test`。
- 新增：`watch/resources/strings/strings.xml`，`AppName` 是「自拍遙控」。
- 新增：`watch/resources/drawables/drawables.xml`、`launcher_icon.png`。圖示是黑底白色相機，尺寸照裝置的 `launcherIcon`。
- 新增：`watch/scripts/env.sh`、`build.sh`、`test.sh`、`run.sh`。
  - 照抄 jiaobei 的同名腳本，只改三處：`DEVICE` 預設 `instinctcrossoveramoled`、`ROOT` 指向 `watch/`、輸出檔名 `selfie.prg`。
- 新增：`watch/source/SelfieApp.mc`，最小可以跑的 `AppBase` 加一個空白的黑底 View。
- 測試：`watch/test/SmokeTest.mc`，照抄 jiaobei 的同名檔案。

- [ ] **步驟 1：建立以上檔案**
- [ ] **步驟 2：編譯**
  - 執行：`bash watch/scripts/build.sh`
  - 預期：產生 `watch/bin/selfie.prg`，而且沒有錯誤。
- [ ] **步驟 3：跑測試**
  - 執行：`bash watch/scripts/test.sh`
  - 預期：輸出有 `PASSED (`，結束代碼是 0。
- [ ] **步驟 4：確認金鑰不會被 commit**
  - 執行：`git status --porcelain`
  - 預期：清單裡沒有 `.der` 或 `.pem` 檔。
- [ ] **步驟 5：Commit**
  - 訊息：`feat(watch): scaffold Connect IQ watch app for Instinct Crossover AMOLED`

### Task 2：手錶的訊息格式和狀態機（純邏輯，含測試）

**檔案：**
- 新增：`watch/source/SelfieProtocol.mc`
- 新增：`watch/source/ShotCounter.mc`
- 新增：`watch/source/RemoteState.mc`
- 測試：`watch/test/SelfieProtocolTest.mc`、`watch/test/ShotCounterTest.mc`、`watch/test/RemoteStateTest.mc`

**介面：**
- 這個 task 提供：
  - `module SelfieProtocol`
    - `function makeShoot(id as Number) as Dictionary`：回傳 `{"cmd"=>"shoot","id"=>id}`。
    - `function parseEvent(msg as Object or Null) as Dictionary or Null`：只有在 `msg` 是 Dictionary、`"evt"` 是 String、`"id"` 是 Number 時，才回傳 `{"evt"=>String,"id"=>Number}`。其他情況都回傳 `null`。
  - `class ShotCounter`
    - `function initialize(stored as Number or Null)`：`stored` 是 `null` 時從 1 開始。
    - `function next() as Number`：回傳目前的值，並把內部值加 1。
    - `function peek() as Number`：回傳下一次 `next()` 會給的值，給存檔用。
  - `class RemoteState`
    - 狀態常數：`IDLE=0`、`SENDING=1`、`ACKED=2`、`FAILED=3`。
    - `function initialize()`：初始狀態是 `IDLE`。
    - `function onPress(id as Number) as Boolean`：只有在 `IDLE`、`ACKED`、`FAILED` 時才切到 `SENDING`，並記下 `id`，回傳 `true`，表示呼叫端要送出訊息。在 `SENDING` 時回傳 `false`。
    - `function onTransmitError() as Void`：`SENDING` 切到 `FAILED`。
    - `function onEvent(evt as Dictionary) as Boolean`：`SENDING` 狀態下收到 `evt["evt"]=="countdown"`，而且 `id` 跟記下的一樣，就切到 `ACKED`，回傳 `true`，表示呼叫端要震動。其他情況回傳 `false`，狀態不變。
    - `function onTimeout() as Void`：`SENDING` 切到 `FAILED`。其他狀態不變。
    - `function state() as Number`
    - `function currentId() as Number or Null`
  - 常數 `SelfieProtocol.ACK_TIMEOUT_MS = 5000`（規格第 7 節：5 秒內沒收到 `countdown` 就算失敗）。

- [ ] **步驟 1：寫會失敗的測試**

  每個測試都是 `(:test) function name(logger as Logger) as Boolean`：

  | 測試 | 斷言 |
  |---|---|
  | `testMakeShoot` | `makeShoot(7)` 的 `"cmd"` 是 `"shoot"`，`"id"` 是 `7` |
  | `testParseEventOk` | `parseEvent({"evt"=>"countdown","id"=>3})` 回傳的 `"id"` 是 `3` |
  | `testParseEventRejectsMalformed` | 以下全部回傳 `null`：`null`、`"x"`、`{"evt"=>"countdown"}`、`{"evt"=>"countdown","id"=>"3"}`、`{"id"=>3}` |
  | `testCounterStartsAtOne` | `new ShotCounter(null).next()` 是 `1`，第二次 `next()` 是 `2` |
  | `testCounterResumesFromStored` | `new ShotCounter(42).next()` 是 `42`，接著 `peek()` 是 `43` |
  | `testPressFromIdleSends` | `onPress(1)` 回傳 `true`，`state()` 是 `SENDING` |
  | `testPressWhileSendingIgnored` | `onPress(1)` 之後再 `onPress(2)`，回傳 `false`，`currentId()` 還是 `1` |
  | `testAckMatchesId` | `onPress(5)` 之後 `onEvent({"evt"=>"countdown","id"=>5})`，回傳 `true`，`state()` 是 `ACKED` |
  | `testMismatchedIdIgnored` | `onPress(5)` 之後 `onEvent({"evt"=>"countdown","id"=>4})`，回傳 `false`，`state()` 是 `SENDING` |
  | `testTimeoutFails` | `onPress(1)` 之後 `onTimeout()`，`state()` 是 `FAILED`；這時再 `onPress(2)`，回傳 `true` |
  | `testTransmitErrorFails` | `onPress(1)` 之後 `onTransmitError()`，`state()` 是 `FAILED` |
  | `testTimeoutAfterAckNoop` | `ACKED` 狀態下 `onTimeout()`，狀態還是 `ACKED` |

- [ ] **步驟 2：跑測試，確認會失敗**
  - 執行：`bash watch/scripts/test.sh`
  - 預期：編譯失敗，訊息是找不到 `SelfieProtocol`、`ShotCounter`、`RemoteState`。
- [ ] **步驟 3：寫出上面介面的三個檔案**
- [ ] **步驟 4：跑測試，確認全部通過**
  - 執行：`bash watch/scripts/test.sh`
  - 預期：`PASSED (`，結束代碼是 0。
- [ ] **步驟 5：Commit**
  - 訊息：`feat(watch): add message protocol, persistent shot counter and remote state machine`

### Task 3：手錶 App 的畫面、按鍵和通訊

**檔案：**
- 修改：`watch/source/SelfieApp.mc`
- 新增：`watch/source/SelfieView.mc`
- 新增：`watch/source/SelfieDelegate.mc`
- 新增：`watch/resources/strings/strings.xml` 和 `watch/resources-zht/strings/strings.xml` 裡的文字

**介面：**
- 這個 task 用到 Task 2 的全部介面。
- 這個 task 提供：可以安裝的 `watch/bin/selfie.prg`。

- [ ] **步驟 1：`SelfieApp`**
  - `onStart` 時：
    - 從 `Application.Storage.getValue("nextId")` 建立 `ShotCounter`。
    - 呼叫 `Communications.registerForPhoneAppMessages(method(:onPhoneMessage))`。
  - `onPhoneMessage(msg as Communications.PhoneAppMessage)`：
    - 把 `msg.data` 交給 `SelfieProtocol.parseEvent`。結果是 `null` 就忽略。
    - 否則呼叫 `RemoteState.onEvent`。回傳 `true` 時，停止逾時計時器，並震動一次 `Attention.vibrate([new Attention.VibeProfile(50, 400)])`。
    - 最後 `WatchUi.requestUpdate()`。
- [ ] **步驟 2：`SelfieDelegate`（`BehaviorDelegate`）**
  - `onSelect`（也就是 START 鍵）：
    1. 先 `id = counter.peek()`。
    2. 如果 `state.onPress(id)` 回傳 `true`：
       - 呼叫 `counter.next()`，並把 `counter.peek()` 存回 `"nextId"`。
       - 短震一次：`VibeProfile(30, 100)`。
       - 呼叫 `Communications.transmit(SelfieProtocol.makeShoot(id), null, listener)`。`listener` 的 `onError` 會呼叫 `state.onTransmitError()`。
       - 啟動 `Timer.Timer`，`ACK_TIMEOUT_MS` 後呼叫 `state.onTimeout()`。
    3. 最後 `requestUpdate()`，回傳 `true`。
  - `onBack`：回傳 `false`，用系統預設的方式離開 App。
- [ ] **步驟 3：`SelfieView`**
  - 黑底，中間畫一個空心圓。
  - 依 `state()` 顯示不同文字（中文在 `resources-zht`，英文在 `resources`）：

    | 狀態 | 中文 | 英文 |
    |---|---|---|
    | `IDLE` | 「START 拍照」 | 「START to shoot」 |
    | `SENDING` | 「傳送中…」 | 「Sending…」 |
    | `ACKED` | 「手機收到 #<id>」 | 「Phone got #<id>」 |
    | `FAILED` | 「手機沒回應」 | 「No reply」 |

  - 進入 `FAILED` 時連續短震兩次：`VibeProfile(50,150)`、`VibeProfile(0,150)`、`VibeProfile(50,150)`。這個震動可以在 delegate 或計時器回呼裡觸發，但每次進入 `FAILED` 只能震一次。
- [ ] **步驟 4：編譯並跑測試**
  - 執行：`bash watch/scripts/build.sh && bash watch/scripts/test.sh`
  - 預期：兩個都成功，測試輸出有 `PASSED (`。
- [ ] **步驟 5：在模擬器上看畫面**
  - 執行：`bash watch/scripts/run.sh`
  - 預期：
    - 一開始畫面顯示「START 拍照」。
    - 按 START 後顯示「傳送中…」。
    - 模擬器沒有連著手機，所以 5 秒內會變成「手機沒回應」，或因為 `onError` 更早變成「手機沒回應」。
    - 截圖存到 `docs/screenshots/phase1-watch-*.png`。
- [ ] **步驟 6：Commit**
  - 訊息：`feat(watch): START sends shoot command, shows phone acknowledgement`

### Task 4：iOS 的 `SelfieCore` package（純邏輯，含測試）

**檔案：**
- 新增：`ios/SelfieCore/Package.swift`
  - `swift-tools-version: 5.9`。
  - platforms 是 `.iOS(.v16)` 和 `.macOS(.v13)`，加 macOS 是為了能在 macOS 主機上直接跑 `swift test`。
  - library 是 `SelfieCore`，test target 是 `SelfieCoreTests`。
- 新增：`ios/SelfieCore/Sources/SelfieCore/Protocol.swift`
- 新增：`ios/SelfieCore/Sources/SelfieCore/ShotDeduper.swift`
- 測試：`ios/SelfieCore/Tests/SelfieCoreTests/ProtocolTests.swift`、`ShotDeduperTests.swift`

**介面：**
- 這個 task 提供：
  - `public enum WatchCommand: Equatable { case shoot(id: Int) }`
  - `public func parseCommand(_ message: Any) -> WatchCommand?`
    - 只有在 `message` 是 `[String: Any]`、`"cmd"` 是 `"shoot"`、`"id"` 是 `Int` 或 `NSNumber`（整數值）時，才回傳指令，其他情況回傳 `nil`。
    - 從 Garmin SDK 收到的 `id` 會是 `NSNumber`，所以兩種型別都要接受。
  - `public enum PhoneReply { static func countdown(id: Int) -> [String: Any] }`：回傳 `["evt": "countdown", "id": id]`。
  - `public struct ShotDeduper`
    - `public init()`
    - `public mutating func shouldHandle(id: Int) -> Bool`：跟上一次接受的 `id` 一樣時回傳 `false`；不一樣時記下這個 `id`，回傳 `true`。

- [ ] **步驟 1：寫會失敗的測試（XCTest）**

  | 測試 | 斷言 |
  |---|---|
  | `testParseShoot` | `parseCommand(["cmd": "shoot", "id": 3])` 等於 `.shoot(id: 3)` |
  | `testParseShootNSNumber` | `parseCommand(["cmd": "shoot", "id": NSNumber(value: 9)] as [String: Any])` 等於 `.shoot(id: 9)` |
  | `testParseRejectsMalformed` | 以下全部回傳 `nil`：`"x"`、`["cmd": "shoot"]`、`["cmd": "shoot", "id": "3"]`、`["cmd": "zoom", "id": 1]`、`[1, 2]` |
  | `testCountdownReply` | `PhoneReply.countdown(id: 4)` 的 `"evt"` 是 `"countdown"`，`"id"` 是 `4` |
  | `testDeduperRejectsRepeat` | `shouldHandle(id: 5)` 回傳 `true`，再一次 `shouldHandle(id: 5)` 回傳 `false` |
  | `testAcceptsLowerIdAfterDifferent` | 依序 `shouldHandle(id: 10)`、`shouldHandle(id: 1)` 都回傳 `true`，模擬手錶重開的情況 |

- [ ] **步驟 2：寫實作**
  - Windows 上沒辦法跑這些測試，除非另外裝 Swift for Windows，所以跑測試是 Task 5 的 CI 步驟。
- [ ] **步驟 3：Commit**
  - 訊息：`feat(ios): add SelfieCore protocol parsing and dedupe`

### Task 5：iOS App 骨架、XcodeGen 和 GitHub Actions 編譯流程

**檔案：**
- 新增：`ios/project.yml`（XcodeGen）
  - target `GarminSelfie`：
    - `platform: iOS`、`deploymentTarget: "16.0"`。
    - bundle ID `com.hmj.garminselfie`。
    - 依賴本地 package `SelfieCore`（`path: SelfieCore`）。
    - 依賴遠端 package `ConnectIQ`，網址是 `https://github.com/garmin/connectiq-companion-app-sdk-ios`。版本固定在實作當下最新的 tag；如果沒有 tag，就固定在 `main` 當下的 commit SHA，並在註解寫明。
    - `OTHER_LDFLAGS: -ObjC`。
  - `info.properties` 要包含以下設定（規格第 8 節）：
    - `CFBundleURLTypes`，scheme 是 `garminselfie-257a68`。
    - `LSApplicationQueriesSchemes: [gcm-ciq]`。
    - `CFBundleDisplayName: 自拍遙控`。
    - `NSBluetoothAlwaysUsageDescription` 和 `NSBluetoothPeripheralUsageDescription`，兩個都寫「用藍牙和 Garmin 手錶溝通」。
    - `UIBackgroundModes: [bluetooth-central]`。
    - 第 1 階段先不加相機和相簿的權限說明，第 2 階段才加。
- 新增：`ios/GarminSelfie/GarminSelfieApp.swift`
  - `@main` App。
  - 在 `.onOpenURL` 裡把 URL 交給 `GarminLink.handleOpenURL(_:)`。
  - 在 App 出現時設定 `UIApplication.shared.isIdleTimerDisabled = true`。
- 新增：`ios/GarminSelfie/GarminLink.swift`，`final class GarminLink: NSObject, ObservableObject`。
  - 實作 `IQDeviceEventDelegate` 和 `IQAppMessageDelegate`。
  - `static let watchAppUUID = UUID(uuidString: "5aeb1698-8bcb-495a-84c0-2e71bdeee9a2")!`，註解指向 `watch/manifest.xml`。
  - `@Published var logLines: [String]`，最多保留 200 行，每行前面加上 `HH:mm:ss`。
  - `init()`：呼叫 `ConnectIQ.sharedInstance().initialize(withUrlScheme: "garminselfie-257a68", uiOverrideDelegate: nil)`，然後讀回已存的手錶清單，並對每支手錶註冊。
  - `func selectDevices()`：呼叫 `showDeviceSelection()`（ObjC 是 `showConnectIQDeviceSelection`，Swift 匯入時改名）。
  - `func handleOpenURL(_ url: URL)`：
    - `url.scheme` 不等於 `garminselfie-257a68` 時，寫一行 log 就結束。
    - 否則呼叫 `parseDeviceSelectionResponse(from:)`。
      - 結果是空的：寫 log，保留原本的清單。
      - 結果不是空的：用 `NSKeyedArchiver` 存進 `UserDefaults`（鍵名 `"devices"`），並對每支手錶執行 `register(forDeviceEvents:delegate:)`，再用 `IQApp(uuid: watchAppUUID, store: watchAppUUID, device:)` 執行 `register(forAppMessages:delegate:)`。
  - `receivedMessage(_:from:)`：
    - 先 `parseCommand`，結果是 `nil` 就寫 log「看不懂的訊息：…」。
    - 再 `ShotDeduper.shouldHandle`，回傳 `false` 就寫 log「重複 #N，略過」。
    - 都通過就寫 log「收到 shoot #N」，然後 `sendMessage(PhoneReply.countdown(id:), to: app, progress: nil, completion:)`。completion 的結果也寫進 log。
  - `deviceStatusChanged(_:status:)`：寫 log，內容是手錶名稱和狀態。
  - 手機沒裝 Garmin Connect 時，SDK 的行為以實作時讀到的文件為準，至少要寫一行 log。
- 新增：`ios/GarminSelfie/ContentView.swift`
  - 上半部是「選擇手錶」按鈕。
  - 下半部是 `ScrollView`，用等寬字型顯示 `logLines`，有新的一行時自動捲到最下面。
- 新增：`.github/workflows/ios.yml`
  - 觸發條件：
    - `push` 和 `pull_request` 時，`paths` 是 `ios/**` 或 `.github/workflows/ios.yml`。
    - `workflow_dispatch`，可以手動觸發。
  - `runs-on: macos-15`，依序執行：
    1. `actions/checkout`。
    2. `brew install xcodegen`。
    3. `cd ios/SelfieCore && swift test`。
    4. `cd ios && xcodegen generate`。
    5. `xcodebuild -project ios/GarminSelfie.xcodeproj -scheme GarminSelfie -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath ios/build CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build`。
    6. 打包：建立 `Payload/`，把 `ios/build/Build/Products/Release-iphoneos/GarminSelfie.app` 複製進去，再 `zip -r GarminSelfie-unsigned.ipa Payload`。
    7. `actions/upload-artifact`，名稱是 `GarminSelfie-unsigned-ipa`。

- [ ] **步驟 1：建立以上檔案**
- [ ] **步驟 2：建立公開的 GitHub repo 並 push**
  - **執行前要先問使用者同意**，因為這會把程式碼公開到網路上。
  - 執行：`gh repo create garmin-selfie-remote --public --source . --push`
  - 預期：建立成功，`git remote -v` 看得到 `origin`。
- [ ] **步驟 3：確認 CI 通過**
  - 執行：`gh run watch --exit-status`
  - 預期：`swift test` 的 6 個測試全部通過，`xcodebuild` 成功，artifact 有上傳。
  - 如果 `xcodebuild` 失敗，照錯誤訊息修改。常見的原因有 package 的版本、`-ObjC` 參數、SDK 的 Swift 名稱跟文件寫的不一樣。修改後重新 push，直到通過。
- [ ] **步驟 4：下載 artifact**
  - 執行：`gh run download --name GarminSelfie-unsigned-ipa --dir C:\Users\huang\garmin-selfie-remote-artifacts`
  - 預期：資料夾裡有 `GarminSelfie-unsigned.ipa`，大小大於 0。
- [ ] **步驟 5：Commit**
  - 訊息：`feat(ios): app skeleton with Garmin link, log panel and CI unsigned build`
  - 這一步可以跟步驟 2 合併。

### Task 6：實機驗收第 1 階段（需要使用者動手）

**檔案：**
- 新增：`docs/decisions/0001-phase1-device-result.md`

- [ ] **步驟 1：引導使用者完成安裝前的準備**
  - 安裝 Sideloadly，以及非 Microsoft Store 版的 iTunes。
  - iPhone 用 USB 連到電腦，並信任這台電腦。
  - 用免費 Apple ID 在 Sideloadly 側載 `GarminSelfie-unsigned.ipa`。
  - 在 iPhone 打開「設定 → 隱私權與安全性 → 開發者模式」，重新開機。
  - 在「設定 → 一般 → VPN 與裝置管理」信任這個開發者。
  - **Apple ID 的帳號密碼由使用者自己輸入。**
- [ ] **步驟 2：把手錶 App 裝到手錶**
  - 手錶用 USB 接上電腦，把 `watch/bin/selfie.prg` 複製到手錶的 `GARMIN/APPS/`，然後拔掉 USB。
  - 預期：手錶的 App 清單裡出現「自拍遙控」。
- [ ] **步驟 3：配對**
  - 打開 iPhone 上的「自拍遙控」，按「選擇手錶」，跳到 Garmin Connect 選好手錶後，會回到我們的 App。
  - 預期：log 出現手錶名稱和「已連線」之類的狀態。
- [ ] **步驟 4：端到端測試**
  - 在手錶上打開 App，iPhone 的 App 要停在前景，然後按 START。
  - 預期：
    - iPhone 的 log 出現「收到 shoot #N」。
    - 手錶顯示「手機收到 #N」，並震動一次。
  - 接著把 iPhone 的 App 關掉，再按一次 START。
    - 預期：手錶在 5 秒內顯示「手機沒回應」，並震動兩次。
  - 再把手錶 App 退出、重新打開，按 START。
    - 預期：iPhone 仍然照常收到，而且 `id` 接著上一次的往上加。
- [ ] **步驟 5：記錄結果**
  - 在 `0001-phase1-device-result.md` 寫下：
    - 每一項是否通過。
    - 從按 START 到手錶震動的大約延遲，用碼表量 5 次取平均。
    - 遇到的問題。
    - 結論：繼續做法 A，或改成做法 B。
  - Commit 訊息：`docs: record phase 1 on-device result`
