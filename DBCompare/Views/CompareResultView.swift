import SwiftUI

struct CompareResultView: View {
    @Bindable var viewModel: DBCompareViewModel

    var body: some View {
        if viewModel.isComparing {
            VStack(spacing: 12) {
                ProgressView()
                Text("DB 비교 중...")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let error = viewModel.errorMessage {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 40))
                    .foregroundStyle(.red)
                Text("오류 발생")
                    .font(.headline)
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.comparisonResult != nil {
            VStack(alignment: .leading, spacing: 0) {
                // Summary bar
                HStack {
                    Image(systemName: "chart.bar.fill")
                        .foregroundStyle(.blue)
                    Text(viewModel.summaryText)
                        .font(.callout)
                    Spacer()
                }
                .padding()
                .background(.bar)

                Divider()

                // Table list
                List(viewModel.tablesWithDiffs, selection: Binding(
                    get: { viewModel.selectedTable?.tableName },
                    set: { id in
                        viewModel.selectedTable = viewModel.tablesWithDiffs.first { $0.tableName == id }
                    }
                )) { table in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(table.tableName)
                                .font(.body.monospaced())
                            Text("DB1: \(table.db1RowCount)행  DB2: \(table.db2RowCount)행")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 8) {
                            if table.addedCount > 0 {
                                Badge(text: "+\(table.addedCount)", color: .green)
                            }
                            if table.deletedCount > 0 {
                                Badge(text: "-\(table.deletedCount)", color: .red)
                            }
                            if table.modifiedCount > 0 {
                                Badge(text: "~\(table.modifiedCount)", color: .orange)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                    .tag(table.tableName)
                }
            }
        } else {
            VStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("비교 결과가 여기에 표시됩니다")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text("두 개의 DB 파일을 선택하고 비교를 시작하세요")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct Badge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.bold())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}
