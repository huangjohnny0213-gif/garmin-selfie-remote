import ConnectIQ
import Foundation
import SelfieCore
import UIKit

/// Talks to the watch app through the Garmin ConnectIQ iOS SDK (1.8.0).
///
/// The SDK headers have no nullability annotations, so every SDK pointer is an
/// implicitly unwrapped optional in Swift. SDK delegate callbacks may arrive
/// off the main thread; everything that touches state hops to main first.
final class GarminLink: NSObject, ObservableObject {
    /// Connect IQ app id of the watch app. Must match the `id` attribute in
    /// `watch/manifest.xml` (5aeb16988bcb495a84c02e71bdeee9a2, written there
    /// without hyphens).
    static let watchAppUUID = UUID(uuidString: "5aeb1698-8bcb-495a-84c0-2e71bdeee9a2")!

    /// URL scheme Garmin Connect Mobile uses to return the device selection.
    /// Must match CFBundleURLSchemes in ios/project.yml.
    static let urlScheme = "garminselfie-257a68"

    private static let devicesKey = "devices"
    private static let maxLogLines = 200

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    @Published private(set) var logLines: [String] = []

    private let connectIQ: ConnectIQ = ConnectIQ.sharedInstance()
    private var deduper = ShotDeduper()
    /// Keeps the registered app instances alive (one per selected watch).
    private var apps: [IQApp] = []

    override init() {
        super.init()
        // nil: the SDK shows its own alert when Garmin Connect is missing.
        connectIQ.initialize(withUrlScheme: Self.urlScheme, uiOverrideDelegate: nil)

        let saved = loadDevices()
        if saved.isEmpty {
            log("還沒有選擇手錶，請按「選擇手錶」")
        } else {
            log("讀回 \(saved.count) 支手錶")
            register(saved)
        }
    }

    // MARK: - Public API

    func selectDevices() {
        // With uiOverrideDelegate nil the SDK shows a default "install Garmin
        // Connect" alert itself; this line makes the situation visible in the log.
        if let gcm = URL(string: "gcm-ciq://"), !UIApplication.shared.canOpenURL(gcm) {
            log("找不到 Garmin Connect App，請先從 App Store 安裝")
        }
        log("開啟 Garmin Connect 選擇手錶…")
        connectIQ.showConnectIQDeviceSelection()
    }

    func handleOpenURL(_ url: URL) {
        guard url.scheme == Self.urlScheme else {
            log("忽略不認得的網址：\(url.absoluteString)")
            return
        }
        let devices = (connectIQ.parseDeviceSelectionResponse(from: url) as? [IQDevice]) ?? []
        if devices.isEmpty {
            log("Garmin Connect 沒有回傳手錶，保留原本的清單")
            return
        }
        log("選擇了 \(devices.count) 支手錶：" + devices.map(Self.name(of:)).joined(separator: "、"))
        saveDevices(devices)
        register(devices)
    }

    // MARK: - Registration and persistence

    private func register(_ devices: [IQDevice]) {
        // Drop earlier registrations so a re-selection does not deliver every
        // message twice.
        connectIQ.unregister(forAllDeviceEvents: self)
        connectIQ.unregister(forAllAppMessages: self)
        apps.removeAll()

        for device in devices {
            connectIQ.register(forDeviceEvents: device, delegate: self)
            let app: IQApp = IQApp(uuid: Self.watchAppUUID, store: Self.watchAppUUID, device: device)
            connectIQ.register(forAppMessages: app, delegate: self)
            apps.append(app)
        }
    }

    private func saveDevices(_ devices: [IQDevice]) {
        do {
            // IQDevice conforms to NSSecureCoding (IQDevice.h).
            let data = try NSKeyedArchiver.archivedData(
                withRootObject: devices as NSArray,
                requiringSecureCoding: true
            )
            UserDefaults.standard.set(data, forKey: Self.devicesKey)
        } catch {
            log("儲存手錶清單失敗：\(error.localizedDescription)")
        }
    }

    private func loadDevices() -> [IQDevice] {
        guard let data = UserDefaults.standard.data(forKey: Self.devicesKey) else {
            return []
        }
        do {
            // Same allow-list as Garmin's example app (DeviceManager.m), with
            // NSArray instead of NSMutableDictionary.
            let object = try NSKeyedUnarchiver.unarchivedObject(
                ofClasses: [NSArray.self, IQDevice.self, NSString.self, NSUUID.self],
                from: data
            )
            return (object as? [IQDevice]) ?? []
        } catch {
            log("讀取手錶清單失敗：\(error.localizedDescription)")
            return []
        }
    }

    // MARK: - Messages

    /// Runs on the main thread.
    private func handleMessage(_ message: Any, from app: IQApp) {
        guard let command = parseCommand(message) else {
            log("看不懂的訊息：\(message)")
            return
        }
        switch command {
        case let .shoot(id):
            handleShoot(id: id, from: app)
        }
    }

    /// Runs on the main thread.
    private func handleShoot(id: Int, from app: IQApp) {
        guard deduper.shouldHandle(id: id) else {
            log("重複 #\(id)，略過")
            return
        }
        log("收到 shoot #\(id)")
        connectIQ.sendMessage(
            PhoneReply.countdown(id: id),
            to: app,
            // The header says progress is "guaranteed to be triggered at least
            // once", so pass an empty block rather than nil.
            progress: { _, _ in },
            completion: { [weak self] result in
                self?.log("回覆 countdown #\(id)：\(Self.describe(result))")
            }
        )
    }

    // MARK: - Logging

    /// Safe to call from any thread.
    private func log(_ text: String) {
        let line = "\(Self.timeFormatter.string(from: Date())) \(text)"
        print(line)
        if Thread.isMainThread {
            append(line)
        } else {
            DispatchQueue.main.async { self.append(line) }
        }
    }

    private func append(_ line: String) {
        logLines.append(line)
        if logLines.count > Self.maxLogLines {
            logLines.removeFirst(logLines.count - Self.maxLogLines)
        }
    }

    private static func name(of device: IQDevice) -> String {
        if let friendly = device.friendlyName, !friendly.isEmpty {
            return friendly
        }
        return device.modelName ?? "?"
    }

    private static func describe(_ status: IQDeviceStatus) -> String {
        switch status {
        case .invalidDevice: return "無效的裝置"
        case .bluetoothNotReady: return "藍牙未開啟"
        case .notFound: return "找不到"
        case .notConnected: return "未連線"
        case .connected: return "已連線"
        @unknown default: return "未知狀態 \(status.rawValue)"
        }
    }

    private static func describe(_ result: IQSendMessageResult) -> String {
        return NSStringFromSendMessageResult(result) ?? "結果 \(result.rawValue)"
    }
}

// MARK: - ConnectIQ delegates

extension GarminLink: IQDeviceEventDelegate, IQAppMessageDelegate {
    // The protocol methods are @optional, so a signature mismatch would compile
    // silently and never be called; the explicit selectors pin them to the
    // Objective-C names in ConnectIQ.h.

    @objc(deviceStatusChanged:status:)
    func deviceStatusChanged(_ device: IQDevice, status: IQDeviceStatus) {
        let name = Self.name(of: device)
        log("手錶 \(name)：\(Self.describe(status))")
    }

    /// SDK 1.8: "connected" does not yet mean ready; this callback does.
    @objc(deviceCharacteristicsDiscovered:)
    func deviceCharacteristicsDiscovered(_ device: IQDevice) {
        log("手錶 \(Self.name(of: device))：可以開始通訊")
    }

    @objc(receivedMessage:fromApp:)
    func receivedMessage(_ message: Any, from app: IQApp) {
        DispatchQueue.main.async {
            self.handleMessage(message, from: app)
        }
    }
}
