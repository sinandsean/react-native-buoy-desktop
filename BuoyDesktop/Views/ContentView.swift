import SwiftUI

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case network = "Network"
    case renders = "Renders"
    case storage = "Storage"
    case routes = "Routes"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "gauge.with.dots.needle.bottom.50percent"
        case .network: return "network"
        case .renders: return "paintbrush"
        case .storage: return "externaldrive"
        case .routes: return "arrow.triangle.branch"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var metricsStore: MetricsStore
    @EnvironmentObject var webSocketServer: WebSocketServer
    @State private var selectedItem: SidebarItem = .dashboard

    var body: some View {
        NavigationSplitView {
            SidebarView(selectedItem: $selectedItem)
        } detail: {
            DetailView(selectedItem: selectedItem)
        }
        .frame(minWidth: 1000, minHeight: 600)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                ConnectionStatusView()
                Spacer()
                Button(action: { metricsStore.clearAll() }) {
                    Label("Clear All", systemImage: "trash")
                }
                .help("Clear all metrics")
            }
        }
    }
}

struct SidebarView: View {
    @Binding var selectedItem: SidebarItem
    @EnvironmentObject var metricsStore: MetricsStore

    var body: some View {
        List(SidebarItem.allCases, selection: $selectedItem) { item in
            NavigationLink(value: item) {
                Label {
                    HStack {
                        Text(item.rawValue)
                        Spacer()
                        badgeView(for: item)
                    }
                } icon: {
                    Image(systemName: item.icon)
                }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 200)
    }

    @ViewBuilder
    func badgeView(for item: SidebarItem) -> some View {
        switch item {
        case .network:
            if metricsStore.networkEvents.count > 0 {
                Text("\(metricsStore.networkEvents.count)")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(8)
            }
        case .renders:
            let hotCount = metricsStore.renderStats.hotComponents
            if hotCount > 0 {
                Text("\(hotCount)")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2))
                    .cornerRadius(8)
            }
        case .storage:
            if metricsStore.storageEvents.count > 0 {
                Text("\(metricsStore.storageEvents.count)")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.purple.opacity(0.2))
                    .cornerRadius(8)
            }
        case .routes:
            if metricsStore.routeEvents.count > 0 {
                Text("\(metricsStore.routeEvents.count)")
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.2))
                    .cornerRadius(8)
            }
        default:
            EmptyView()
        }
    }
}

struct DetailView: View {
    let selectedItem: SidebarItem

    var body: some View {
        switch selectedItem {
        case .dashboard:
            DashboardView()
        case .network:
            NetworkView()
        case .renders:
            RendersView()
        case .storage:
            StorageView()
        case .routes:
            RoutesView()
        }
    }
}

struct ConnectionStatusView: View {
    @EnvironmentObject var webSocketServer: WebSocketServer

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(webSocketServer.isRunning ? Color.green : Color.red)
                .frame(width: 8, height: 8)

            if webSocketServer.isRunning {
                Text("Port \(webSocketServer.port)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if !webSocketServer.connectedClients.isEmpty {
                    Text("• \(webSocketServer.connectedClients.count) connected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Disconnected")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }
}

#Preview {
    ContentView()
        .environmentObject(MetricsStore())
        .environmentObject(WebSocketServer())
}
