import SwiftUI

struct WordSearchView: View {
    @Bindable var viewModel: WordSearchViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let error = viewModel.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                .padding()
            }

            if viewModel.searchResults.isEmpty && !viewModel.isSearching {
                if !viewModel.searchText.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 30))
                            .foregroundStyle(.secondary)
                        Text("검색 결과가 없습니다")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                List(viewModel.searchResults, selection: Binding(
                    get: { viewModel.selectedEntry?.id },
                    set: { id in
                        viewModel.selectedEntry = viewModel.searchResults.first { $0.id == id }
                    }
                )) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(entry.word.wordNm)
                                .font(.body.bold())
                            if !entry.word.wordPos.isEmpty {
                                Text(entry.word.wordPos)
                                    .font(.caption2)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(Capsule())
                            }
                            Spacer()
                            Text(entry.dbLabel)
                                .font(.caption2.bold())
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(entry.dbLabel == "DB1" ? Color.red.opacity(0.12) : Color.blue.opacity(0.12))
                                .foregroundStyle(entry.dbLabel == "DB1" ? .red : .blue)
                                .clipShape(Capsule())
                        }
                        Text(entry.word.wordMean)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        if let tables = entry.word.relatedTables, !tables.isEmpty {
                            Text("연관 테이블 \(tables.count)개")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 2)
                    .tag(entry.id)
                }
            }
        }
    }
}
