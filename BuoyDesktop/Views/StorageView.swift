import SwiftUI

struct StorageView: View {
    @EnvironmentObject var metricsStore: MetricsStore
    @State private var selectedEvent: StorageEvent?
    @State private var searchText = ""
    @State private var filterOperation: String?

    var filteredEvents: [StorageEvent] {
        metricsStore.storageEvents.filter { event in
            let matchesSearch = searchText.isEmpty ||
                event.key.localizedCaseInsensitiveContains(searchText)

            let matchesOperation = filterOperation == nil || event.operation == filterOperation

            return matchesSearch && matchesOperation
        }
    }

    var uniqueOperations: [String] {
        Array(Set(metricsStore.storageEvents.map { $0.operation })).sorted()
    }

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                // Stats
                HStack(spacing: 24) {
                    StatBadge(label: "Total", value: "\(metricsStore.storageEvents.count)", color: .purple)

                    let reads = metricsStore.storageEvents.filter { $0.operation.lowercased().contains("get") || $0.operation.lowercased().contains("read") }.count
                    StatBadge(label: "Reads", value: "\(reads)", color: .blue)

                    let writes = metricsStore.storageEvents.filter { $0.operation.lowercased().contains("set") || $0.operation.lowercased().contains("write") }.count
                    StatBadge(label: "Writes", value: "\(writes)", color: .green)

                    let deletes = metricsStore.storageEvents.filter { $0.operation.lowercased().contains("delete") || $0.operation.lowercased().contains("remove") }.count
                    StatBadge(label: "Deletes", value: "\(deletes)", color: .red)

                    Spacer()
                }
                .padding()
                .background(Color(nsColor: .controlBackgroundColor))

                Divider()

                // Filters
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField("Search by key...", text: $searchText)
                        .textFieldStyle(.plain)

                    Picker("Operation", selection: $filterOperation) {
                        Text("All Operations").tag(nil as String?)
                        ForEach(uniqueOperations, id: \.self) { op in
                            Text(op).tag(op as String?)
                        }
                    }
                    .frame(width: 140)

                    Button(action: { metricsStore.clearStorage() }) {
                        Image(systemName: "trash")
                    }
                }
                .padding()

                Divider()

                // List
                if filteredEvents.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "externaldrive")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No storage events")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredEvents, selection: $selectedEvent) { event in
                        StorageEventRow(event: event)
                            .tag(event)
                    }
                    .listStyle(.plain)
                }
            }
            .frame(minWidth: 400)

            // Detail
            if let event = selectedEvent {
                StorageDetailView(event: event)
                    .frame(minWidth: 300)
            } else {
                VStack {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Select an event to view details")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

struct StorageEventRow: View {
    let event: StorageEvent

    var body: some View {
        HStack(spacing: 12) {
            Text(event.operation)
                .font(.caption)
                .fontWeight(.bold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(operationColor.opacity(0.2))
                .foregroundColor(operationColor)
                .cornerRadius(4)
                .frame(width: 70)

            Text(event.key)
                .font(.system(.caption, design: .monospaced))
                .lineLimit(1)

            Spacer()

            Text(event.storageType)
                .font(.caption2)
                .foregroundColor(.secondary)

            Text(event.formattedTime)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    var operationColor: Color {
        let op = event.operation.lowercased()
        if op.contains("get") || op.contains("read") {
            return .blue
        } else if op.contains("set") || op.contains("write") {
            return .green
        } else if op.contains("delete") || op.contains("remove") {
            return .red
        } else {
            return .gray
        }
    }
}

struct StorageDetailView: View {
    let event: StorageEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(event.operation)
                        .font(.headline)
                    Spacer()
                    Text(event.storageType)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(event.key)
                    .font(.system(.subheadline, design: .monospaced))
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
                    if let value = event.value {
                        SectionHeader(title: "Value")
                        CodeBlock(content: value.prettyPrinted)
                    } else {
                        Text("No value")
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
            }
        }
    }
}

#Preview {
    StorageView()
        .environmentObject(MetricsStore())
}
