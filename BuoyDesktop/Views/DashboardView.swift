import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var metricsStore: MetricsStore
    @EnvironmentObject var webSocketServer: WebSocketServer

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Connection Status
                ConnectionCard()

                // Stats Grid
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    StatCard(
                        title: "Network Requests",
                        value: "\(metricsStore.networkStats.total)",
                        subtitle: "\(metricsStore.networkStats.successful) successful",
                        icon: "network",
                        color: .blue
                    )

                    StatCard(
                        title: "Components",
                        value: "\(metricsStore.renderStats.totalComponents)",
                        subtitle: "\(metricsStore.renderStats.totalRenders) renders",
                        icon: "paintbrush",
                        color: .orange
                    )

                    StatCard(
                        title: "Storage Ops",
                        value: "\(metricsStore.storageEvents.count)",
                        subtitle: "operations",
                        icon: "externaldrive",
                        color: .purple
                    )

                    StatCard(
                        title: "Route Changes",
                        value: "\(metricsStore.routeEvents.count)",
                        subtitle: "navigations",
                        icon: "arrow.triangle.branch",
                        color: .green
                    )
                }

                // Performance Metrics
                if let perf = metricsStore.performanceMetrics {
                    PerformanceCard(metrics: perf)
                }

                HStack(spacing: 16) {
                    // Recent Network Activity
                    RecentNetworkCard()

                    // Hot Components
                    HotComponentsCard()
                }
            }
            .padding()
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

struct ConnectionCard: View {
    @EnvironmentObject var webSocketServer: WebSocketServer

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: webSocketServer.isRunning ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundColor(webSocketServer.isRunning ? .green : .red)
                    .font(.title2)

                VStack(alignment: .leading) {
                    Text(webSocketServer.isRunning ? "Server Running" : "Server Stopped")
                        .font(.headline)
                    Text("ws://localhost:\(webSocketServer.port)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if !webSocketServer.connectedClients.isEmpty {
                    VStack(alignment: .trailing) {
                        Text("\(webSocketServer.connectedClients.count) Device(s)")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        ForEach(webSocketServer.connectedClients) { client in
                            Text(client.deviceInfo?.displayName ?? "Unknown Device")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
            }

            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))

            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)

            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct PerformanceCard: View {
    let metrics: PerformanceMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Performance")
                .font(.headline)

            HStack(spacing: 24) {
                PerformanceMetric(
                    label: "FPS",
                    value: metrics.formattedFPS,
                    icon: "speedometer"
                )

                PerformanceMetric(
                    label: "JS CPU",
                    value: metrics.jsThreadCPU.map { String(format: "%.1f%%", $0) } ?? "-",
                    icon: "cpu"
                )

                PerformanceMetric(
                    label: "UI CPU",
                    value: metrics.uiThreadCPU.map { String(format: "%.1f%%", $0) } ?? "-",
                    icon: "cpu"
                )

                PerformanceMetric(
                    label: "Memory",
                    value: metrics.formattedMemory,
                    icon: "memorychip"
                )
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct PerformanceMetric: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct RecentNetworkCard: View {
    @EnvironmentObject var metricsStore: MetricsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Network")
                .font(.headline)

            if metricsStore.networkEvents.isEmpty {
                Text("No network activity")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(metricsStore.networkEvents.prefix(5)) { event in
                    HStack {
                        Text(event.method)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(methodColor(event.method).opacity(0.2))
                            .cornerRadius(4)

                        Text(event.path)
                            .font(.caption)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        Spacer()

                        if let status = event.status {
                            Text("\(status)")
                                .font(.caption)
                                .foregroundColor(statusColor(status))
                        } else if event.error != nil {
                            Text("Error")
                                .font(.caption)
                                .foregroundColor(.red)
                        } else {
                            ProgressView()
                                .scaleEffect(0.5)
                        }
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    func methodColor(_ method: String) -> Color {
        switch method.uppercased() {
        case "GET": return .blue
        case "POST": return .green
        case "PUT": return .orange
        case "DELETE": return .red
        case "PATCH": return .purple
        default: return .gray
        }
    }

    func statusColor(_ status: Int) -> Color {
        switch status {
        case 200..<300: return .green
        case 300..<400: return .blue
        case 400..<500: return .orange
        case 500..<600: return .red
        default: return .gray
        }
    }
}

struct HotComponentsCard: View {
    @EnvironmentObject var metricsStore: MetricsStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hot Components")
                .font(.headline)

            let hotComponents = metricsStore.renderEvents
                .sorted { $0.renderCount > $1.renderCount }
                .prefix(5)

            if hotComponents.isEmpty {
                Text("No render data")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(Array(hotComponents)) { event in
                    HStack {
                        Circle()
                            .fill(heatColor(event.heatLevel))
                            .frame(width: 8, height: 8)

                        Text(event.displayName)
                            .font(.caption)
                            .lineLimit(1)

                        Spacer()

                        Text("\(event.renderCount)x")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(heatColor(event.heatLevel))
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    func heatColor(_ level: RenderEvent.HeatLevel) -> Color {
        switch level {
        case .cold: return .green
        case .warm: return .yellow
        case .hot: return .orange
        case .critical: return .red
        }
    }
}

#Preview {
    DashboardView()
        .environmentObject(MetricsStore())
        .environmentObject(WebSocketServer())
}
