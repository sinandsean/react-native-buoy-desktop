import Foundation
import Network
import Combine

@MainActor
class WebSocketServer: ObservableObject {
    @Published var isRunning = false
    @Published var connectedClients: [ConnectedClient] = []
    @Published var port: UInt16 = 8347

    var metricsStore: MetricsStore?

    private var listener: NWListener?
    private var connections: [NWConnection] = []

    struct ConnectedClient: Identifiable, Equatable {
        let id: String
        let deviceInfo: DeviceInfo?
        let connectedAt: Date

        static func == (lhs: ConnectedClient, rhs: ConnectedClient) -> Bool {
            lhs.id == rhs.id
        }
    }

    func start() {
        guard !isRunning else { return }

        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true

            let wsOptions = NWProtocolWebSocket.Options()
            wsOptions.autoReplyPing = true
            params.defaultProtocolStack.applicationProtocols.insert(wsOptions, at: 0)

            listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)

            listener?.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in
                    switch state {
                    case .ready:
                        self?.isRunning = true
                        print("🚀 WebSocket server started on port \(self?.port ?? 0)")
                    case .failed(let error):
                        print("❌ Server failed: \(error)")
                        self?.isRunning = false
                    case .cancelled:
                        self?.isRunning = false
                    default:
                        break
                    }
                }
            }

            listener?.newConnectionHandler = { [weak self] connection in
                Task { @MainActor in
                    self?.handleNewConnection(connection)
                }
            }

            listener?.start(queue: .main)
        } catch {
            print("❌ Failed to start server: \(error)")
        }
    }

    func stop() {
        listener?.cancel()
        connections.forEach { $0.cancel() }
        connections.removeAll()
        connectedClients.removeAll()
        isRunning = false
    }

    func restart() {
        stop()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)
            self.start()
        }
    }

    private func handleNewConnection(_ connection: NWConnection) {
        let clientId = UUID().uuidString
        connections.append(connection)

        connection.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                switch state {
                case .ready:
                    print("✅ Client connected: \(clientId)")
                    let client = ConnectedClient(id: clientId, deviceInfo: nil, connectedAt: Date())
                    self?.connectedClients.append(client)
                    self?.startReceiving(from: connection, clientId: clientId)
                case .failed(let error):
                    print("❌ Client failed: \(error)")
                    self?.removeClient(clientId)
                case .cancelled:
                    self?.removeClient(clientId)
                default:
                    break
                }
            }
        }

        connection.start(queue: .main)
    }

    private func removeClient(_ clientId: String) {
        connectedClients.removeAll { $0.id == clientId }
        connections.removeAll { $0.state == .cancelled }
    }

    private func startReceiving(from connection: NWConnection, clientId: String) {
        receiveNextMessage(from: connection, clientId: clientId)
    }

    private nonisolated func receiveNextMessage(from connection: NWConnection, clientId: String) {
        connection.receiveMessage { [weak self] content, context, isComplete, error in
            guard let self = self else { return }

            if let error = error {
                print("❌ Receive error: \(error)")
                return
            }

            if let content = content, let context = context {
                Task { @MainActor in
                    self.processWebSocketMessage(content, context: context, clientId: clientId)
                }
            }

            if connection.state == .ready {
                self.receiveNextMessage(from: connection, clientId: clientId)
            }
        }
    }

    private func processWebSocketMessage(_ data: Data, context: NWConnection.ContentContext, clientId: String) {
        guard let metadata = context.protocolMetadata.first as? NWProtocolWebSocket.Metadata else {
            return
        }

        switch metadata.opcode {
        case .text:
            if let text = String(data: data, encoding: .utf8) {
                handleTextMessage(text, clientId: clientId)
            }
        case .binary:
            handleBinaryMessage(data, clientId: clientId)
        case .ping:
            print("📍 Ping received")
        case .pong:
            print("📍 Pong received")
        case .close:
            print("👋 Close received from \(clientId)")
            removeClient(clientId)
        default:
            break
        }
    }

    private func handleTextMessage(_ text: String, clientId: String) {
        guard let data = text.data(using: .utf8) else { return }

        do {
            let decoder = JSONDecoder()
            let message = try decoder.decode(MetricsMessage.self, from: data)
            processMetricsMessage(message, clientId: clientId)
        } catch {
            print("❌ Failed to decode message: \(error)")
            print("📝 Raw message: \(text.prefix(500))")
        }
    }

    private func handleBinaryMessage(_ data: Data, clientId: String) {
        handleTextMessage(String(data: data, encoding: .utf8) ?? "", clientId: clientId)
    }

    private func processMetricsMessage(_ message: MetricsMessage, clientId: String) {
        guard let store = metricsStore else { return }

        switch message.type {
        case .networkEvent:
            if let payload = message.payload?.value as? [String: Any] {
                print("📡 Network event payload: id=\(payload["id"] ?? "nil"), status=\(payload["status"] ?? "nil"), duration=\(payload["duration"] ?? "nil")")
                if let jsonData = try? JSONSerialization.data(withJSONObject: payload),
                   let event = try? JSONDecoder().decode(NetworkEvent.self, from: jsonData) {
                    store.addNetworkEvent(event)
                } else {
                    print("❌ Failed to decode NetworkEvent from payload")
                }
            } else {
                print("❌ NetworkEvent payload is not a dictionary")
            }

        case .renderEvent:
            if let payload = message.payload?.value as? [String: Any],
               let jsonData = try? JSONSerialization.data(withJSONObject: payload),
               let event = try? JSONDecoder().decode(RenderEvent.self, from: jsonData) {
                store.addRenderEvent(event)
            }

        case .performance:
            if let payload = message.payload?.value as? [String: Any],
               let jsonData = try? JSONSerialization.data(withJSONObject: payload),
               let metrics = try? JSONDecoder().decode(PerformanceMetrics.self, from: jsonData) {
                store.updatePerformanceMetrics(metrics)
            }

        case .storageEvent:
            if let payload = message.payload?.value as? [String: Any],
               let jsonData = try? JSONSerialization.data(withJSONObject: payload),
               let event = try? JSONDecoder().decode(StorageEvent.self, from: jsonData) {
                store.addStorageEvent(event)
            }

        case .routeEvent:
            if let payload = message.payload?.value as? [String: Any],
               let jsonData = try? JSONSerialization.data(withJSONObject: payload),
               let event = try? JSONDecoder().decode(RouteEvent.self, from: jsonData) {
                store.addRouteEvent(event)
            }

        case .deviceInfo:
            if let payload = message.payload?.value as? [String: Any],
               let jsonData = try? JSONSerialization.data(withJSONObject: payload),
               let deviceInfo = try? JSONDecoder().decode(DeviceInfo.self, from: jsonData) {
                updateClientDeviceInfo(clientId: clientId, deviceInfo: deviceInfo)
            }

        case .clearAll:
            store.clearAll()

        case .ping:
            break

        case .pong:
            break
        }
    }

    private func updateClientDeviceInfo(clientId: String, deviceInfo: DeviceInfo) {
        if let index = connectedClients.firstIndex(where: { $0.id == clientId }) {
            let client = connectedClients[index]
            connectedClients[index] = ConnectedClient(
                id: client.id,
                deviceInfo: deviceInfo,
                connectedAt: client.connectedAt
            )
        }
    }

    func broadcast(_ message: MetricsMessage) {
        guard let data = try? JSONEncoder().encode(message),
              let text = String(data: data, encoding: .utf8) else {
            return
        }

        let metadata = NWProtocolWebSocket.Metadata(opcode: .text)
        let context = NWConnection.ContentContext(identifier: "textMessage", metadata: [metadata])

        for connection in connections where connection.state == .ready {
            connection.send(content: text.data(using: .utf8), contentContext: context, completion: .idempotent)
        }
    }
}
