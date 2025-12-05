import SwiftUI

@main
struct BuoyDesktopApp: App {
    @StateObject private var metricsStore = MetricsStore()
    @StateObject private var webSocketServer = WebSocketServer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(metricsStore)
                .environmentObject(webSocketServer)
                .onAppear {
                    webSocketServer.metricsStore = metricsStore
                    webSocketServer.start()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 1200, height: 800)

        Settings {
            SettingsView()
                .environmentObject(webSocketServer)
        }
    }
}
