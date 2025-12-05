import Foundation

struct NetworkEvent: Identifiable, Codable, Hashable {
    let id: String
    let method: String
    let url: String
    let host: String
    let path: String
    let timestamp: Double
    var status: Int?
    var duration: Double?
    var requestHeaders: [String: String]?
    var requestData: AnyCodable?
    var requestSize: Int?
    var responseHeaders: [String: String]?
    var responseData: AnyCodable?
    var responseSize: Int?
    var error: String?
    var operationName: String?

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: NetworkEvent, rhs: NetworkEvent) -> Bool {
        lhs.id == rhs.id
    }

    var statusCategory: StatusCategory {
        guard let status = status else { return .pending }
        switch status {
        case 200..<300: return .success
        case 300..<400: return .redirect
        case 400..<500: return .clientError
        case 500..<600: return .serverError
        default: return .unknown
        }
    }

    var formattedDuration: String {
        guard let duration = duration else { return "-" }
        if duration < 1000 {
            return String(format: "%.0fms", duration)
        } else {
            return String(format: "%.2fs", duration / 1000)
        }
    }

    var formattedSize: String {
        let size = (responseSize ?? 0) + (requestSize ?? 0)
        return ByteFormatter.format(size)
    }

    var formattedTimestamp: String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }

    enum StatusCategory {
        case pending, success, redirect, clientError, serverError, unknown

        var color: String {
            switch self {
            case .pending: return "gray"
            case .success: return "green"
            case .redirect: return "blue"
            case .clientError: return "orange"
            case .serverError: return "red"
            case .unknown: return "gray"
            }
        }
    }
}

struct AnyCodable: Codable, Equatable {
    let value: Any

    init(_ value: Any) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if container.decodeNil() {
            self.value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            self.value = bool
        } else if let int = try? container.decode(Int.self) {
            self.value = int
        } else if let double = try? container.decode(Double.self) {
            self.value = double
        } else if let string = try? container.decode(String.self) {
            self.value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            self.value = array.map { $0.value }
        } else if let dictionary = try? container.decode([String: AnyCodable].self) {
            self.value = dictionary.mapValues { $0.value }
        } else {
            self.value = NSNull()
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()

        switch value {
        case is NSNull:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dictionary as [String: Any]:
            try container.encode(dictionary.mapValues { AnyCodable($0) })
        default:
            try container.encodeNil()
        }
    }

    static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        switch (lhs.value, rhs.value) {
        case (is NSNull, is NSNull):
            return true
        case let (l as Bool, r as Bool):
            return l == r
        case let (l as Int, r as Int):
            return l == r
        case let (l as Double, r as Double):
            return l == r
        case let (l as String, r as String):
            return l == r
        default:
            return false
        }
    }

    var prettyPrinted: String {
        // Convert value to JSON-serializable format first
        let jsonCompatibleValue = Self.makeJSONCompatible(value)

        // Check if value is valid for JSON serialization
        guard JSONSerialization.isValidJSONObject(jsonCompatibleValue) else {
            // For primitive types (String, Int, Bool, Double), try wrapping in array
            if JSONSerialization.isValidJSONObject([jsonCompatibleValue]) {
                do {
                    let data = try JSONSerialization.data(withJSONObject: [jsonCompatibleValue], options: [.prettyPrinted])
                    if let string = String(data: data, encoding: .utf8),
                       string.hasPrefix("["),
                       string.hasSuffix("]") {
                        // Remove the array wrapper
                        let trimmed = String(string.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
                        return trimmed
                    }
                } catch {}
            }
            return String(describing: value)
        }

        do {
            let data = try JSONSerialization.data(withJSONObject: jsonCompatibleValue, options: [.prettyPrinted, .sortedKeys])
            if let string = String(data: data, encoding: .utf8) {
                return string
            }
        } catch {
            // Fallback to string description if serialization fails
        }
        return String(describing: value)
    }

    // Recursively convert AnyCodable and other non-JSON types to JSON-compatible types
    private static func makeJSONCompatible(_ value: Any) -> Any {
        switch value {
        case let anyCodable as AnyCodable:
            return makeJSONCompatible(anyCodable.value)
        case is NSNull:
            return NSNull()
        case let bool as Bool:
            return bool
        case let int as Int:
            return int
        case let double as Double:
            return double
        case let string as String:
            return string
        case let array as [Any]:
            return array.map { makeJSONCompatible($0) }
        case let dictionary as [String: Any]:
            return dictionary.mapValues { makeJSONCompatible($0) }
        default:
            return String(describing: value)
        }
    }
}

struct ByteFormatter {
    static func format(_ bytes: Int) -> String {
        if bytes < 1024 {
            return "\(bytes) B"
        } else if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", Double(bytes) / 1024)
        } else {
            return String(format: "%.2f MB", Double(bytes) / (1024 * 1024))
        }
    }
}
