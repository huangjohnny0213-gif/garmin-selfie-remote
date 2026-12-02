import SwiftUI
import UIKit

@main
struct GarminSelfieApp: App {
    @StateObject private var link = GarminLink()

    var body: some Scene {
        WindowGroup {
            ContentView(link: link)
                .onAppear {
                    // Keep the screen on while the remote is in use.
                    UIApplication.shared.isIdleTimerDisabled = true
                }
                .onOpenURL { url in
                    // Garmin Connect Mobile returns the device selection here.
                    link.handleOpenURL(url)
                }
        }
    }
}
