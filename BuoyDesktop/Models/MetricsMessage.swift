import Foundation

enum MetricsMessageType: String, Codable {
    case networkEvent = "network"
    case renderEvent = "render"
    case performance = "performance"
    case storageEvent = "storage"
    case routeEvent = "route"
    case clearAll = "clear"
    case ping = "ping"
    case pong = "pong"
    case deviceInfo = "deviceInfo"
}

struct MetricsMessage: Codable {
    let type: MetricsMessageType
    let payload: AnyCodable?
    let timestamp: Double?

    init(type: MetricsMessageType, payload: Any? = nil) {
        self.type = type
        self.payload = payload.map { AnyCodable($0) }
        self.timestamp = Date().timeIntervalSince1970 * 1000
    }
}

struct DeviceInfo: Codable, Equatable {
    let platform: String
    let osVersion: String
    let deviceName: String
    let appName: String
    let appVersion: String
    let bundleId: String?

    var displayName: String {
        "\(appName) (\(platform))"
    }
}

struct StorageEvent: Identifiable, Codable, Hashable {
    let id: String
    let operation: String
    let key: String
    var value: AnyCodable?
    let timestamp: Double
    let storageType: String

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: StorageEvent, rhs: StorageEvent) -> Bool {
        lhs.id == rhs.id
    }

    var formattedTime: String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }
}

struct RouteEvent: Identifiable, Codable, Hashable {
    let id: String
    let routeName: String
    let params: AnyCodable?
    let timestamp: Double
    let action: String

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: RouteEvent, rhs: RouteEvent) -> Bool {
        lhs.id == rhs.id
    }

    var formattedTime: String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }
}
