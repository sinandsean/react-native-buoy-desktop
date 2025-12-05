import SwiftUI

struct NetworkView: View {
    @EnvironmentObject var metricsStore: MetricsStore
    @State private var selectedEvent: NetworkEvent?
    @State private var searchText = ""
    @State private var filterMethod: String?
    @State private var filterStatus: StatusFilter = .all

    enum StatusFilter: String, CaseIterable {
        case all = "All"
        case success = "2xx"
        case redirect = "3xx"
        case clientError = "4xx"
        case serverError = "5xx"
        case pending = "Pending"
        case error = "Error"
    }

    var filteredEvents: [NetworkEvent] {
        metricsStore.networkEvents.filter { event in
            let matchesSearch = searchText.isEmpty ||
                event.url.localizedCaseInsensitiveContains(searchText) ||
                event.method.localizedCaseInsensitiveContains(searchText) ||
                (event.operationName?.localizedCaseInsensitiveContains(searchText) ?? false)

            let matchesMethod = filterMethod == nil || event.method == filterMethod

            let matchesStatus: Bool
            switch filterStatus {
            case .all:
                matchesStatus = true
            case .success:
                matchesStatus = (event.status ?? 0) >= 200 && (event.status ?? 0) < 300
            case .redirect:
                matchesStatus = (event.status ?? 0) >= 300 && (event.status ?? 0) < 400
            case .clientError:
                matchesStatus = (event.status ?? 0) >= 400 && (event.status ?? 0) < 500
            case .serverError:
                matchesStatus = (event.status ?? 0) >= 500
            case .pending:
                matchesStatus = event.status == nil && event.error == nil
            case .error:
                matchesStatus = event.error != nil
            }

            return matchesSearch && matchesMethod && matchesStatus
        }
    }

    var uniqueMethods: [String] {
        Array(Set(metricsStore.networkEvents.map { $0.method })).sorted()
    }

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                // Stats Bar
                NetworkStatsBar(stats: metricsStore.networkStats)

                Divider()

                // Filters
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField("Search URL, method, or operation...", text: $searchText)
                        .textFieldStyle(.plain)

                    Picker("Method", selection: $filterMethod) {
                        Text("All Methods").tag(nil as String?)
                        ForEach(uniqueMethods, id: \.self) { method in
                            Text(method).tag(method as String?)
                        }
                    }
                    .frame(width: 120)

                    Picker("Status", selection: $filterStatus) {
                        ForEach(StatusFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .frame(width: 100)

                    Button(action: { metricsStore.clearNetwork() }) {
                        Image(systemName: "trash")
                    }
                    .help("Clear network events")
                }
                .padding()

                Divider()

                // Event List
                if filteredEvents.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "network.slash")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No network events")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredEvents, selection: $selectedEvent) { event in
                        NetworkEventRow(event: event, isSelected: selectedEvent?.id == event.id)
                            .tag(event)
                    }
                    .listStyle(.plain)
                }
            }
            .frame(minWidth: 400)

            // Detail Panel
            if let event = selectedEvent {
                NetworkDetailView(event: event)
                    .frame(minWidth: 400)
            } else {
                VStack {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Select a request to view details")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct NetworkStatsBar: View {
    let stats: MetricsStore.NetworkStats

    var body: some View {
        HStack(spacing: 24) {
            StatBadge(label: "Total", value: "\(stats.total)", color: .blue)
            StatBadge(label: "Success", value: "\(stats.successful)", color: .green)
            StatBadge(label: "Failed", value: "\(stats.failed)", color: .red)
            StatBadge(label: "Pending", value: "\(stats.pending)", color: .orange)

            Spacer()

            Text("Avg: \(stats.formattedAvgDuration)")
                .font(.caption)
                .foregroundColor(.secondary)

            Text("↑ \(ByteFormatter.format(stats.totalDataSent))")
                .font(.caption)
                .foregroundColor(.secondary)

            Text("↓ \(ByteFormatter.format(stats.totalDataReceived))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

struct StatBadge: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
        }
    }
}

struct NetworkEventRow: View {
    let event: NetworkEvent
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Method Badge
            Text(event.method)
                .font(.caption)
                .fontWeight(.bold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(methodColor.opacity(0.2))
                .foregroundColor(methodColor)
                .cornerRadius(4)
                .frame(width: 60)

            // Status
            Group {
                if let status = event.status {
                    Text("\(status)")
                        .foregroundColor(statusColor(status))
                } else if event.error != nil {
                    Text("ERR")
                        .foregroundColor(.red)
                } else {
                    ProgressView()
                        .scaleEffect(0.6)
                }
            }
            .font(.caption)
            .fontWeight(.medium)
            .frame(width: 40)

            // URL/Path
            VStack(alignment: .leading, spacing: 2) {
                if let opName = event.operationName {
                    Text(opName)
                        .font(.caption)
                        .foregroundColor(.purple)
                }
                Text(event.path)
                    .font(.system(.caption, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(event.host)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Duration
            Text(event.formattedDuration)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .trailing)

            // Size
            Text(event.formattedSize)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 70, alignment: .trailing)

            // Time
            Text(event.formattedTimestamp)
                .font(.caption2)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }

    var methodColor: Color {
        switch event.method.uppercased() {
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

struct NetworkDetailView: View {
    let event: NetworkEvent
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(event.method)
                        .font(.headline)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(methodColor.opacity(0.2))
                        .foregroundColor(methodColor)
                        .cornerRadius(4)

                    if let status = event.status {
                        Text("\(status)")
                            .font(.headline)
                            .foregroundColor(statusColor(status))
                    }

                    Spacer()

                    Text(event.formattedDuration)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Text(event.url)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .lineLimit(3)

                if let error = event.error {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding(8)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Tabs
            Picker("", selection: $selectedTab) {
                Text("Request").tag(0)
                Text("Response").tag(1)
                Text("Headers").tag(2)
            }
            .pickerStyle(.segmented)
            .padding()

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch selectedTab {
                    case 0:
                        RequestContent(event: event)
                    case 1:
                        ResponseContent(event: event)
                    case 2:
                        HeadersContent(event: event)
                    default:
                        EmptyView()
                    }
                }
                .padding()
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    var methodColor: Color {
        switch event.method.uppercased() {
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

struct RequestContent: View {
    let event: NetworkEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let data = event.requestData {
                SectionHeader(title: "Request Body")
                CodeBlock(content: data.prettyPrinted)
            } else {
                Text("No request body")
                    .foregroundColor(.secondary)
            }

            if let size = event.requestSize {
                Text("Size: \(ByteFormatter.format(size))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct ResponseContent: View {
    let event: NetworkEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let data = event.responseData {
                SectionHeader(title: "Response Body")
                CodeBlock(content: data.prettyPrinted)
            } else if event.status == nil {
                Text("Response pending...")
                    .foregroundColor(.secondary)
            } else {
                Text("No response body")
                    .foregroundColor(.secondary)
            }

            if let size = event.responseSize {
                Text("Size: \(ByteFormatter.format(size))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct HeadersContent: View {
    let event: NetworkEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Request Headers")
            if let requestHeaders = event.requestHeaders, !requestHeaders.isEmpty {
                HeadersList(headers: requestHeaders)
            } else {
                Text("No request headers")
                    .foregroundColor(.secondary)
            }

            if let responseHeaders = event.responseHeaders {
                SectionHeader(title: "Response Headers")
                if responseHeaders.isEmpty {
                    Text("No response headers")
                        .foregroundColor(.secondary)
                } else {
                    HeadersList(headers: responseHeaders)
                }
            }
        }
    }
}

struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundColor(.secondary)
    }
}

struct CodeBlock: View {
    let content: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(content)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .padding()
        }
        .background(Color(nsColor: .textBackgroundColor))
        .cornerRadius(8)
    }
}

struct HeadersList: View {
    let headers: [String: String]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(headers.sorted(by: { $0.key < $1.key }), id: \.key) { key, value in
                HStack(alignment: .top) {
                    Text(key)
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                    Text(": ")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.secondary)
                    Text(value)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                }
            }
        }
        .padding()
        .background(Color(nsColor: .textBackgroundColor))
        .cornerRadius(8)
    }
}

#Preview {
    NetworkView()
        .environmentObject(MetricsStore())
}
