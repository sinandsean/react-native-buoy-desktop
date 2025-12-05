import Foundation

struct RenderEvent: Identifiable, Codable, Hashable {
    let id: String
    let componentName: String
    let displayName: String
    var renderCount: Int
    let firstRenderTime: Double
    var lastRenderTime: Double
    var duration: Double?
    var cause: RenderCause?
    var renderHistory: [RenderHistoryItem]?

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: RenderEvent, rhs: RenderEvent) -> Bool {
        lhs.id == rhs.id
    }

    var formattedLastRender: String {
        let date = Date(timeIntervalSince1970: lastRenderTime / 1000)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }

    var heatLevel: HeatLevel {
        switch renderCount {
        case 0..<5: return .cold
        case 5..<15: return .warm
        case 15..<30: return .hot
        default: return .critical
        }
    }

    enum HeatLevel {
        case cold, warm, hot, critical

        var colorName: String {
            switch self {
            case .cold: return "green"
            case .warm: return "yellow"
            case .hot: return "orange"
            case .critical: return "red"
            }
        }
    }
}

struct RenderCause: Codable, Equatable {
    let type: String
    var changedKeys: [String]?
    var hookIndices: [Int]?

    var description: String {
        switch type {
        case "mount": return "Initial Mount"
        case "props": return "Props: \(changedKeys?.joined(separator: ", ") ?? "unknown")"
        case "state": return "State Change"
        case "hooks": return "Hook: \(hookIndices?.map { String($0) }.joined(separator: ", ") ?? "unknown")"
        case "parent": return "Parent Re-render"
        default: return "Unknown"
        }
    }
}

struct RenderHistoryItem: Identifiable, Codable, Equatable {
    let id: String
    let timestamp: Double
    let cause: RenderCause
    let renderNumber: Int

    var formattedTime: String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }
}

struct PerformanceMetrics: Codable, Equatable {
    var fps: Double?
    var jsThreadCPU: Double?
    var uiThreadCPU: Double?
    var memoryUsage: Int?
    var timestamp: Double

    var formattedMemory: String {
        guard let memory = memoryUsage else { return "-" }
        return ByteFormatter.format(memory)
    }

    var formattedFPS: String {
        guard let fps = fps else { return "-" }
        return String(format: "%.1f", fps)
    }
}
