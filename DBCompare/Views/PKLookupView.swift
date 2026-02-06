import SwiftUI

struct PKLookupView: View {
    let pkValue: String
    let db1Path: String
    let db2Path: String

    @Environment(\.dismiss) private var dismiss
    @State private var lookupResult: LookupResponse?
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let bridge = PythonBridge()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Image(systemName: "key.fill")
                    .foregroundStyle(.orange)
                Text("PK: \(pkValue)")
                    .font(.title3.bold().monospaced())
                Spacer()
                Button("닫기") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
            }
            .padding()
            .background(.bar)

            Divider()

            if isLoading {
                VStack {
                    ProgressView()
                    Text("연관 데이터 조회 중...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = errorMessage {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.title)
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let result = lookupResult {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        DBLookupSection(label: "DB1", tables: result.db1 ?? [:], color: .red)
                        DBLookupSection(label: "DB2", tables: result.db2 ?? [:], color: .blue)
                    }
                    .padding()
                }
            }
        }
        .task {
            await performLookup()
        }
    }

    private func performLookup() async {
        do {
            let result = try await bridge.lookup(db1Path: db1Path, db2Path: db2Path, pkValue: pkValue)
            await MainActor.run {
                self.lookupResult = result
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
}

struct DBLookupSection: View {
    let label: String
    let tables: [String: RelatedTableData]
    let color: Color

    private var sortedTables: [(key: String, value: RelatedTableData)] {
        tables.sorted { $0.key < $1.key }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle().fill(color).frame(width: 10, height: 10)
                Text(label)
                    .font(.title3.bold())
                Text("(\(tables.count)개 테이블)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if tables.isEmpty {
                Text("연관 데이터 없음")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding()
            } else {
                ForEach(sortedTables, id: \.key) { tableName, tableData in
                    RelatedTableSection(tableName: tableName, data: tableData)
                }
            }
        }
    }
}
