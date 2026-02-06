import SwiftUI

struct TableDiffDetailView: View {
    let table: TableComparison
    let db1Path: String
    let db2Path: String

    @State private var addedPage = 0
    @State private var deletedPage = 0
    @State private var modifiedPage = 0
    @State private var lookupPK: String?

    private let pageSize = 50

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text(table.tableName)
                        .font(.title2.bold().monospaced())
                    HStack(spacing: 16) {
                        Label("DB1: \(table.db1RowCount)행", systemImage: "cylinder.split.1x2")
                        Label("DB2: \(table.db2RowCount)행", systemImage: "cylinder.split.1x2")
                        if let pk = table.primaryKey {
                            Label("PK: \(pk)", systemImage: "key")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        if table.addedCount > 0 {
                            Label("+\(table.addedCount) 추가", systemImage: "plus.circle.fill")
                                .font(.callout.bold())
                                .foregroundStyle(.green)
                        }
                        if table.deletedCount > 0 {
                            Label("-\(table.deletedCount) 삭제", systemImage: "minus.circle.fill")
                                .font(.callout.bold())
                                .foregroundStyle(.red)
                        }
                        if table.modifiedCount > 0 {
                            Label("~\(table.modifiedCount) 수정", systemImage: "pencil.circle.fill")
                                .font(.callout.bold())
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.top, 2)

                    if table.truncated {
                        Label("결과가 1000행으로 제한되었습니다", systemImage: "exclamationmark.triangle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                // Added
                if table.addedCount > 0 {
                    DiffSection(title: "추가된 행 (\(table.addedCount)개)", color: .green, icon: "plus.circle.fill") {
                        RowTable(columns: table.columns, rows: pagedSlice(table.added, page: addedPage), highlightColor: .green)
                        PageControls(currentPage: $addedPage, totalItems: table.added.count, pageSize: pageSize)
                    }
                }

                // Deleted
                if table.deletedCount > 0 {
                    DiffSection(title: "삭제된 행 (\(table.deletedCount)개)", color: .red, icon: "minus.circle.fill") {
                        RowTable(columns: table.columns, rows: pagedSlice(table.deleted, page: deletedPage), highlightColor: .red)
                        PageControls(currentPage: $deletedPage, totalItems: table.deleted.count, pageSize: pageSize)
                    }
                }

                // Modified
                if table.modifiedCount > 0 {
                    DiffSection(title: "수정된 행 (\(table.modifiedCount)개)", color: .orange, icon: "pencil.circle.fill") {
                        let paged = pagedSlice(table.modified, page: modifiedPage)
                        ForEach(paged) { mod in
                            ModifiedRowView(row: mod, columns: table.columns) {
                                lookupPK = mod.primaryKeyValue
                            }
                        }
                        PageControls(currentPage: $modifiedPage, totalItems: table.modified.count, pageSize: pageSize)
                    }
                }
            }
            .padding()
        }
        .sheet(isPresented: Binding(
            get: { lookupPK != nil },
            set: { if !$0 { lookupPK = nil } }
        )) {
            if let pk = lookupPK {
                PKLookupView(pkValue: pk, db1Path: db1Path, db2Path: db2Path)
                    .frame(minWidth: 700, minHeight: 500)
            }
        }
    }

    private func pagedSlice<T>(_ array: [T], page: Int) -> [T] {
        let start = page * pageSize
        let end = min(start + pageSize, array.count)
        guard start < array.count else { return [] }
        return Array(array[start..<end])
    }
}

struct DiffSection<Content: View>: View {
    let title: String
    let color: Color
    let icon: String
    let content: Content

    init(title: String, color: Color, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.color = color
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        DisclosureGroup {
            content
                .padding(.top, 4)
        } label: {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(color)
        }
        .padding(12)
        .background(color.opacity(0.04))
        .cornerRadius(8)
    }
}

struct RowTable: View {
    let columns: [String]
    let rows: [[String: String]]
    let highlightColor: Color

    var body: some View {
        if rows.isEmpty {
            Text("데이터 없음")
                .foregroundStyle(.secondary)
                .font(.caption)
        } else {
            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(columns, id: \.self) { col in
                            Text(col)
                                .font(.caption.bold())
                                .frame(minWidth: 120, alignment: .leading)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                        }
                    }
                    .background(highlightColor.opacity(0.08))

                    ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                        HStack(spacing: 0) {
                            ForEach(columns, id: \.self) { col in
                                Text(row[col] ?? "")
                                    .font(.caption.monospaced())
                                    .frame(minWidth: 120, alignment: .leading)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .lineLimit(2)
                            }
                        }
                        .background(idx % 2 == 0 ? Color.clear : Color.gray.opacity(0.04))
                        Divider()
                    }
                }
            }
        }
    }
}

struct ModifiedRowView: View {
    let row: ModifiedRow
    let columns: [String]
    var onLookup: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("PK: \(row.primaryKeyValue)")
                    .font(.caption.bold().monospaced())
                Spacer()
                Text("변경 \(row.changedColumns.count)개 컬럼")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Button(action: onLookup) {
                    Label("연관 정보", systemImage: "magnifyingglass")
                        .font(.caption2)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }

            // 변경된 컬럼
            VStack(alignment: .leading, spacing: 6) {
                ForEach(row.changedColumns, id: \.self) { col in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(col)
                            .font(.caption.bold().monospaced())
                            .foregroundStyle(.secondary)
                        HStack(alignment: .top, spacing: 6) {
                            Text("DB1")
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.red.opacity(0.7))
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                            Text(row.db1Row[col] ?? "")
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                        HStack(alignment: .top, spacing: 6) {
                            Text("DB2")
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Color.green.opacity(0.7))
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                            Text(row.db2Row[col] ?? "")
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }

            // 변경되지 않은 컬럼도 표시 (접혀있음)
            let unchangedCols = columns.filter { !row.changedColumns.contains($0) }
            if !unchangedCols.isEmpty {
                DisclosureGroup("변경되지 않은 컬럼 (\(unchangedCols.count)개)") {
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(unchangedCols, id: \.self) { col in
                            HStack(alignment: .top, spacing: 8) {
                                Text(col)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                    .frame(minWidth: 120, alignment: .leading)
                                Text(row.db1Row[col] ?? "")
                                    .font(.caption2.monospaced())
                                    .textSelection(.enabled)
                            }
                        }
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.06))
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.orange.opacity(0.2), lineWidth: 1)
        )
    }
}

struct PageControls: View {
    @Binding var currentPage: Int
    let totalItems: Int
    let pageSize: Int

    private var totalPages: Int {
        max(1, (totalItems + pageSize - 1) / pageSize)
    }

    var body: some View {
        if totalPages > 1 {
            HStack {
                Button(action: { currentPage = max(0, currentPage - 1) }) {
                    Image(systemName: "chevron.left")
                }
                .disabled(currentPage == 0)

                Text("\(currentPage + 1) / \(totalPages)")
                    .font(.caption)

                Button(action: { currentPage = min(totalPages - 1, currentPage + 1) }) {
                    Image(systemName: "chevron.right")
                }
                .disabled(currentPage >= totalPages - 1)

                Spacer()
            }
            .padding(.top, 4)
        }
    }
}
