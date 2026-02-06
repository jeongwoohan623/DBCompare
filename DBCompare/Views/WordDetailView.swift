import SwiftUI

struct WordDetailView: View {
    let entry: SearchResultEntry

    private var word: WordResult { entry.word }
    private var related: [String: RelatedTableData] { word.relatedTables ?? [:] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(word.wordNm)
                            .font(.largeTitle.bold())
                        if !word.wordPhonetic.isEmpty {
                            Text("/\(word.wordPhonetic)/")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(entry.dbLabel)
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(entry.dbLabel == "DB1" ? Color.red.opacity(0.12) : Color.blue.opacity(0.12))
                            .foregroundStyle(entry.dbLabel == "DB1" ? .red : .blue)
                            .clipShape(Capsule())
                    }
                    HStack(spacing: 8) {
                        if !word.wordPos.isEmpty {
                            Text(word.wordPos)
                                .font(.callout)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Capsule())
                        }
                        Text("코드: \(word.wordCd)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(word.wordMean)
                        .font(.title3)
                }

                Divider()

                // 연관 테이블 데이터 전부 표시
                if related.isEmpty {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.orange)
                        Text("연관 테이블 데이터가 없습니다 (word_cd: \(word.wordCd))")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.05))
                    .cornerRadius(8)
                } else {
                    ForEach(relatedTablesSorted, id: \.key) { tableName, tableData in
                        RelatedTableSection(tableName: tableName, data: tableData)
                    }
                }
            }
            .padding()
        }
    }

    private var relatedTablesSorted: [(key: String, value: RelatedTableData)] {
        related.sorted { $0.key < $1.key }
    }
}

/// 연관 테이블 한 개를 표시하는 섹션
struct RelatedTableSection: View {
    let tableName: String
    let data: RelatedTableData

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "tablecells")
                    .foregroundStyle(.blue)
                Text(tableName)
                    .font(.headline.monospaced())
                Text("(\(data.rows.count)건, 매칭: \(data.matchColumn))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 0) {
                    // Header
                    HStack(spacing: 0) {
                        ForEach(data.columns, id: \.self) { col in
                            Text(col)
                                .font(.caption.bold())
                                .frame(minWidth: 130, alignment: .leading)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                        }
                    }
                    .background(Color.blue.opacity(0.08))

                    ForEach(Array(data.rows.enumerated()), id: \.offset) { idx, row in
                        HStack(spacing: 0) {
                            ForEach(data.columns, id: \.self) { col in
                                Text(row[col] ?? "")
                                    .font(.caption.monospaced())
                                    .frame(minWidth: 130, alignment: .leading)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .lineLimit(3)
                                    .textSelection(.enabled)
                            }
                        }
                        .background(idx % 2 == 0 ? Color.clear : Color.gray.opacity(0.04))
                        Divider()
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gray.opacity(0.04))
        .cornerRadius(10)
    }
}

struct DetailSection<Content: View>: View {
    let title: String
    let icon: String
    let content: Content

    init(title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(10)
    }
}
