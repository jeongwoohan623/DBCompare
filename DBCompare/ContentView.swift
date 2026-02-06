import SwiftUI

struct ContentView: View {
    @State private var compareVM = DBCompareViewModel()
    @State private var searchVM = WordSearchViewModel()

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                FilePickerView(compareVM: compareVM, searchVM: searchVM)

                Divider()

                if !searchVM.searchResults.isEmpty {
                    WordSearchView(viewModel: searchVM)
                }
            }
            .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 400)
        } content: {
            CompareResultView(viewModel: compareVM)
                .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 500)
        } detail: {
            detailContent
        }
        .frame(minWidth: 900, minHeight: 600)
        .onChange(of: compareVM.selectedTable?.tableName) { _, newValue in
            if newValue != nil {
                searchVM.selectedEntry = nil
            }
        }
        .onChange(of: searchVM.selectedEntry?.id) { _, newValue in
            if newValue != nil {
                compareVM.selectedTable = nil
            }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        if let entry = searchVM.selectedEntry {
            WordDetailView(entry: entry)
        } else if let selectedTable = compareVM.selectedTable {
            TableDiffDetailView(
                table: selectedTable,
                db1Path: compareVM.db1Path ?? "",
                db2Path: compareVM.db2Path ?? ""
            )
            .id(selectedTable.tableName)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "sidebar.right")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("테이블 또는 단어를 선택하세요")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

#Preview {
    ContentView()
}
