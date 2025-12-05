import SwiftUI

struct RoutesView: View {
    @EnvironmentObject var metricsStore: MetricsStore
    @State private var selectedEvent: RouteEvent?
    @State private var searchText = ""

    var filteredEvents: [RouteEvent] {
        metricsStore.routeEvents.filter { event in
            searchText.isEmpty ||
            event.routeName.localizedCaseInsensitiveContains(searchText) ||
            event.action.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                // Stats
                HStack(spacing: 24) {
                    StatBadge(label: "Total", value: "\(metricsStore.routeEvents.count)", color: .green)

                    let pushes = metricsStore.routeEvents.filter { $0.action.lowercased().contains("push") }.count
                    StatBadge(label: "Pushes", value: "\(pushes)", color: .blue)

                    let pops = metricsStore.routeEvents.filter { $0.action.lowercased().contains("pop") }.count
                    StatBadge(label: "Pops", value: "\(pops)", color: .orange)

                    Spacer()
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))

                Divider()

                // Search
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField("Search routes...", text: $searchText)
                        .textFieldStyle(.plain)

                    Button(action: { metricsStore.clearRoutes() }) {
                        Image(systemName: "trash")
                    }
                }
                .padding()

                Divider()

                // List
                if filteredEvents.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No route events")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredEvents, selection: $selectedEvent) { event in
                        RouteEventRow(event: event)
                            .tag(event)
                    }
                    .listStyle(.plain)
                }
            }
            .frame(minWidth: 400)

            // Detail
            if let event = selectedEvent {
                RouteDetailView(event: event)
                    .frame(minWidth: 300)
            } else {
                VStack {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Select a route to view details")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct RouteEventRow: View {
    let event: RouteEvent

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: actionIcon)
                .foregroundColor(actionColor)
                .frame(width: 20)

            Text(event.action)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(actionColor.opacity(0.1))
                .cornerRadius(4)

            Text(event.routeName)
                .font(.system(.body, design: .monospaced))
                .lineLimit(1)

            Spacer()

            if event.params != nil {
                Image(systemName: "ellipsis.circle")
                    .foregroundColor(.secondary)
            }

            Text(event.formattedTime)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    var actionIcon: String {
        let action = event.action.lowercased()
        if action.contains("push") {
            return "arrow.right.circle"
        } else if action.contains("pop") {
            return "arrow.left.circle"
        } else if action.contains("replace") {
            return "arrow.triangle.swap"
        } else if action.contains("reset") {
            return "arrow.counterclockwise.circle"
        } else {
            return "arrow.triangle.branch"
        }
    }

    var actionColor: Color {
        let action = event.action.lowercased()
        if action.contains("push") {
            return .blue
        } else if action.contains("pop") {
            return .orange
        } else if action.contains("replace") {
            return .purple
        } else if action.contains("reset") {
            return .red
        } else {
            return .green
        }
    }
}

struct RouteDetailView: View {
    let event: RouteEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(event.action)
                        .font(.headline)
                    Spacer()
                }

                Text(event.routeName)
                    .font(.system(.title3, design: .monospaced))
                    .textSelection(.enabled)

                Text(event.formattedTime)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let params = event.params {
                        SectionHeader(title: "Route Params")
                        CodeBlock(content: params.prettyPrinted)
                    } else {
                        Text("No route params")
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
            }
        }
    }
}

#Preview {
    RoutesView()
        .environmentObject(MetricsStore())
}
