import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var webSocketServer: WebSocketServer
    @State private var portText: String = "8347"

    var body: some View {
        Form {
            Section("WebSocket Server") {
                HStack {
                    Text("Port:")
                    TextField("Port", text: $portText)
                        .frame(width: 100)

                    Button("Apply") {
                        if let port = UInt16(portText) {
                            webSocketServer.port = port
                            webSocketServer.restart()
                        }
                    }
                    .disabled(portText == String(webSocketServer.port))
                }

                HStack {
                    Circle()
                        .fill(webSocketServer.isRunning ? Color.green : Color.red)
                        .frame(width: 8, height: 8)

                    Text(webSocketServer.isRunning ? "Running" : "Stopped")

                    Spacer()

                    if webSocketServer.isRunning {
                        Button("Stop") {
                            webSocketServer.stop()
                        }
                    } else {
                        Button("Start") {
                            webSocketServer.start()
                        }
                    }
                }
            }

            Section("Connection URL") {
                Text("ws://localhost:\(webSocketServer.port)")
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)

                Text("Use this URL in your React Native app to connect to BuoyDesktop")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Connected Devices") {
                if webSocketServer.connectedClients.isEmpty {
                    Text("No devices connected")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(webSocketServer.connectedClients) { client in
                        HStack {
                            Image(systemName: "iphone")
                            VStack(alignment: .leading) {
                                Text(client.deviceInfo?.displayName ?? "Unknown Device")
                                Text(client.deviceInfo?.osVersion ?? "")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("Connected")
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 450, height: 350)
        .onAppear {
            portText = String(webSocketServer.port)
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(WebSocketServer())
}
