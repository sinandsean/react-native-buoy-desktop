import SwiftUI

struct RendersView: View {
    @EnvironmentObject var metricsStore: MetricsStore
    @State private var selectedRender: RenderEvent?
    @State private var searchText = ""
    @State private var sortOrder: SortOrder = .renderCount
    @State private var filterHeat: HeatFilter = .all

    enum SortOrder: String, CaseIterable {
        case renderCount = "Render Count"
        case lastRender = "Last Render"
        case name = "Name"
    }

    enum HeatFilter: String, CaseIterable {
        case all = "All"
        case cold = "Cold"
        case warm = "Warm"
        case hot = "Hot"
        case critical = "Critical"
    }

    var filteredEvents: [RenderEvent] {
        var events = metricsStore.renderEvents.filter { event in
            let matchesSearch = searchText.isEmpty ||
                event.displayName.localizedCaseInsensitiveContains(searchText) ||
                event.componentName.localizedCaseInsensitiveContains(searchText)

            let matchesHeat: Bool
            switch filterHeat {
            case .all: matchesHeat = true
            case .cold: matchesHeat = event.heatLevel == .cold
            case .warm: matchesHeat = event.heatLevel == .warm
            case .hot: matchesHeat = event.heatLevel == .hot
            case .critical: matchesHeat = event.heatLevel == .critical
            }

            return matchesSearch && matchesHeat
        }

        switch sortOrder {
        case .renderCount:
            events.sort { $0.renderCount > $1.renderCount }
        case .lastRender:
            events.sort { $0.lastRenderTime > $1.lastRenderTime }
        case .name:
            events.sort { $0.displayName < $1.displayName }
        }

        return events
    }

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                // Stats Bar
                RenderStatsBar(stats: metricsStore.renderStats)

                Divider()

                // Filters
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField("Search components...", text: $searchText)
                        .textFieldStyle(.plain)

                    Picker("Sort", selection: $sortOrder) {
                        ForEach(SortOrder.allCases, id: \.self) { order in
                            Text(order.rawValue).tag(order)
                        }
                    }
                    .frame(width: 140)

                    Picker("Heat", selection: $filterHeat) {
                        ForEach(HeatFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .frame(width: 100)

                    Button(action: { metricsStore.clearRenders() }) {
                        Image(systemName: "trash")
                    }
                    .help("Clear render events")
                }
                .padding()

                Divider()

                // Component List
                if filteredEvents.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "paintbrush")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No render events")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredEvents, selection: $selectedRender) { event in
                        RenderEventRow(event: event, isSelected: selectedRender?.id == event.id)
                            .tag(event)
                    }
                    .listStyle(.plain)
                }
            }
            .frame(minWidth: 400)

            // Detail Panel
            if let event = selectedRender {
                RenderDetailView(event: event)
                    .frame(minWidth: 350)
            } else {
                VStack {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Select a component to view details")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct RenderStatsBar: View {
    let stats: MetricsStore.RenderStats

    var body: some View {
        HStack(spacing: 24) {
            StatBadge(label: "Components", value: "\(stats.totalComponents)", color: .blue)
            StatBadge(label: "Total Renders", value: "\(stats.totalRenders)", color: .purple)
            StatBadge(label: "Hot Components", value: "\(stats.hotComponents)", color: .orange)

            Spacer()

            HStack(spacing: 12) {
                HeatLegend(color: .green, label: "Cold (<5)")
                HeatLegend(color: .yellow, label: "Warm (5-14)")
                HeatLegend(color: .orange, label: "Hot (15-29)")
                HeatLegend(color: .red, label: "Critical (30+)")
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

struct HeatLegend: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

struct RenderEventRow: View {
    let event: RenderEvent
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Heat Indicator
            Circle()
                .fill(heatColor)
                .frame(width: 12, height: 12)

            // Component Info
            VStack(alignment: .leading, spacing: 2) {
                Text(event.displayName)
                    .font(.system(.body, design: .monospaced))
                    .fontWeight(.medium)

                if event.componentName != event.displayName {
                    Text(event.componentName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Render Count Badge
            Text("\(event.renderCount)x")
                .font(.system(.caption, design: .rounded))
                .fontWeight(.bold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(heatColor.opacity(0.2))
                .foregroundColor(heatColor)
                .cornerRadius(8)

            // Last Cause
            if let cause = event.cause {
                Text(cause.type)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(4)
            }

            // Last Render Time
            Text(event.formattedLastRender)
                .font(.caption2)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }

    var heatColor: Color {
        switch event.heatLevel {
        case .cold: return .green
        case .warm: return .yellow
        case .hot: return .orange
        case .critical: return .red
        }
    }
}

struct RenderDetailView: View {
    let event: RenderEvent
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Circle()
                        .fill(heatColor)
                        .frame(width: 16, height: 16)

                    Text(event.displayName)
                        .font(.headline)

                    Spacer()

                    Text("\(event.renderCount) renders")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(heatColor)
                }

                if event.componentName != event.displayName {
                    Text(event.componentName)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.secondary)
                }

                HStack {
                    Label("First: \(formatTime(event.firstRenderTime))", systemImage: "clock")
                    Spacer()
                    Label("Last: \(formatTime(event.lastRenderTime))", systemImage: "clock.fill")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Tabs
            Picker("", selection: $selectedTab) {
                Text("Last Cause").tag(0)
                Text("History").tag(1)
            }
            .pickerStyle(.segmented)
            .padding()

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch selectedTab {
                    case 0:
                        RenderCauseContent(event: event)
                    case 1:
                        RenderHistoryContent(event: event)
                    default:
                        EmptyView()
                    }
                }
                .padding()
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    var heatColor: Color {
        switch event.heatLevel {
        case .cold: return .green
        case .warm: return .yellow
        case .hot: return .orange
        case .critical: return .red
        }
    }

    func formatTime(_ timestamp: Double) -> String {
        let date = Date(timeIntervalSince1970: timestamp / 1000)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

struct RenderCauseContent: View {
    let event: RenderEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let cause = event.cause {
                SectionHeader(title: "Render Cause")

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: causeIcon(cause.type))
                            .foregroundColor(.purple)
                        Text(cause.description)
                            .font(.system(.body, design: .monospaced))
                    }

                    if let keys = cause.changedKeys, !keys.isEmpty {
                        Text("Changed Props:")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        ForEach(keys, id: \.self) { key in
                            Text("• \(key)")
                                .font(.system(.caption, design: .monospaced))
                                .padding(.leading, 16)
                        }
                    }

                    if let hooks = cause.hookIndices, !hooks.isEmpty {
                        Text("Changed Hooks:")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        ForEach(hooks, id: \.self) { index in
                            Text("• Hook #\(index)")
                                .font(.system(.caption, design: .monospaced))
                                .padding(.leading, 16)
                        }
                    }
                }
                .padding()
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(8)
            } else {
                Text("No cause information available")
                    .foregroundColor(.secondary)
            }

            if let duration = event.duration {
                SectionHeader(title: "Render Duration")
                Text(String(format: "%.2fms", duration))
                    .font(.system(.title2, design: .rounded))
                    .fontWeight(.semibold)
            }
        }
    }

    func causeIcon(_ type: String) -> String {
        switch type {
        case "mount": return "plus.circle"
        case "props": return "shippingbox"
        case "state": return "memorychip"
        case "hooks": return "link"
        case "parent": return "arrow.up.circle"
        default: return "questionmark.circle"
        }
    }
}

struct RenderHistoryContent: View {
    let event: RenderEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let history = event.renderHistory, !history.isEmpty {
                SectionHeader(title: "Render History (Last \(history.count))")

                ForEach(history.reversed()) { item in
                    HStack {
                        Text("#\(item.renderNumber)")
                            .font(.system(.caption, design: .rounded))
                            .fontWeight(.bold)
                            .foregroundColor(.secondary)
                            .frame(width: 40)

                        Text(item.cause.type)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(4)

                        if let keys = item.cause.changedKeys, !keys.isEmpty {
                            Text(keys.joined(separator: ", "))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        Text(item.formattedTime)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)

                    Divider()
                }
            } else {
                Text("No render history available")
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    RendersView()
        .environmentObject(MetricsStore())
}
