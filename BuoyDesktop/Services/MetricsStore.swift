import Foundation
import Combine

@MainActor
class MetricsStore: ObservableObject {
    @Published var networkEvents: [NetworkEvent] = []
    @Published var renderEvents: [RenderEvent] = []
    @Published var storageEvents: [StorageEvent] = []
    @Published var routeEvents: [RouteEvent] = []
    @Published var performanceMetrics: PerformanceMetrics?
    @Published var performanceHistory: [PerformanceMetrics] = []

    private let maxEvents = 500
    private let maxPerformanceHistory = 100

    // MARK: - Network Stats

    var networkStats: NetworkStats {
        let total = networkEvents.count
        let successful = networkEvents.filter { ($0.status ?? 0) >= 200 && ($0.status ?? 0) < 300 }.count
        let failed = networkEvents.filter { $0.error != nil || ($0.status ?? 0) >= 400 }.count
        let pending = networkEvents.filter { $0.status == nil && $0.error == nil }.count

        let completedEvents = networkEvents.filter { $0.duration != nil }
        let avgDuration = completedEvents.isEmpty ? 0 :
            completedEvents.compactMap { $0.duration }.reduce(0, +) / Double(completedEvents.count)

        let totalSent = networkEvents.compactMap { $0.requestSize }.reduce(0, +)
        let totalReceived = networkEvents.compactMap { $0.responseSize }.reduce(0, +)

        return NetworkStats(
            total: total,
            successful: successful,
            failed: failed,
            pending: pending,
            avgDuration: avgDuration,
            totalDataSent: totalSent,
            totalDataReceived: totalReceived
        )
    }

    struct NetworkStats {
        let total: Int
        let successful: Int
        let failed: Int
        let pending: Int
        let avgDuration: Double
        let totalDataSent: Int
        let totalDataReceived: Int

        var formattedAvgDuration: String {
            if avgDuration < 1000 {
                return String(format: "%.0fms", avgDuration)
            } else {
                return String(format: "%.2fs", avgDuration / 1000)
            }
        }
    }

    // MARK: - Render Stats

    var renderStats: RenderStats {
        let total = renderEvents.count
        let totalRenders = renderEvents.map { $0.renderCount }.reduce(0, +)
        let hotComponents = renderEvents.filter { $0.heatLevel == .hot || $0.heatLevel == .critical }.count

        return RenderStats(
            totalComponents: total,
            totalRenders: totalRenders,
            hotComponents: hotComponents
        )
    }

    struct RenderStats {
        let totalComponents: Int
        let totalRenders: Int
        let hotComponents: Int
    }

    // MARK: - Add Events

    func addNetworkEvent(_ event: NetworkEvent) {
        if let index = networkEvents.firstIndex(where: { $0.id == event.id }) {
            networkEvents[index] = event
        } else {
            networkEvents.insert(event, at: 0)
            if networkEvents.count > maxEvents {
                networkEvents.removeLast()
            }
        }
    }

    func addRenderEvent(_ event: RenderEvent) {
        if let index = renderEvents.firstIndex(where: { $0.componentName == event.componentName }) {
            var existing = renderEvents[index]
            existing.renderCount = event.renderCount
            existing.lastRenderTime = event.lastRenderTime
            existing.cause = event.cause
            existing.duration = event.duration
            if let newHistory = event.renderHistory {
                existing.renderHistory = newHistory
            }
            renderEvents[index] = existing
        } else {
            renderEvents.insert(event, at: 0)
            if renderEvents.count > maxEvents {
                renderEvents.removeLast()
            }
        }
    }

    func addStorageEvent(_ event: StorageEvent) {
        storageEvents.insert(event, at: 0)
        if storageEvents.count > maxEvents {
            storageEvents.removeLast()
        }
    }

    func addRouteEvent(_ event: RouteEvent) {
        routeEvents.insert(event, at: 0)
        if routeEvents.count > maxEvents {
            routeEvents.removeLast()
        }
    }

    func updatePerformanceMetrics(_ metrics: PerformanceMetrics) {
        performanceMetrics = metrics
        performanceHistory.append(metrics)
        if performanceHistory.count > maxPerformanceHistory {
            performanceHistory.removeFirst()
        }
    }

    // MARK: - Clear

    func clearAll() {
        networkEvents.removeAll()
        renderEvents.removeAll()
        storageEvents.removeAll()
        routeEvents.removeAll()
        performanceHistory.removeAll()
        performanceMetrics = nil
    }

    func clearNetwork() {
        networkEvents.removeAll()
    }

    func clearRenders() {
        renderEvents.removeAll()
    }

    func clearStorage() {
        storageEvents.removeAll()
    }

    func clearRoutes() {
        routeEvents.removeAll()
    }
}
