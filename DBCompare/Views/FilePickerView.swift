import SwiftUI
import UniformTypeIdentifiers

struct FilePickerView: View {
    @Bindable var compareVM: DBCompareViewModel
    @Bindable var searchVM: WordSearchViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DB 비교")
                .font(.headline)

            DBDropZone(
                label: "DB 1 (기준)",
                fileName: compareVM.db1FileName,
                onDrop: { compareVM.setDB1(url: $0) }
            )

            DBDropZone(
                label: "DB 2 (비교 대상)",
                fileName: compareVM.db2FileName,
                onDrop: { compareVM.setDB2(url: $0) }
            )

            Button(action: { compareVM.compareDatabases() }) {
                if compareVM.isComparing {
                    ProgressView()
                        .controlSize(.small)
                        .frame(maxWidth: .infinity)
                } else {
                    Text("비교 실행")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!compareVM.canCompare)

            Divider()

            Text("단어 검색")
                .font(.headline)

            HStack(spacing: 8) {
                TextField("검색어 입력", text: $searchVM.searchText)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        if searchVM.canSearch {
                            searchVM.search()
                        }
                    }
                Button("검색") {
                    searchVM.search()
                }
                .disabled(!searchVM.canSearch)
            }

            if searchVM.isSearching {
                HStack {
                    ProgressView()
                        .controlSize(.small)
                    Text("검색 중...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text("검색 대상: \(searchTargetLabel)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .onChange(of: compareVM.db1Path) { _, newValue in
            searchVM.db1Path = newValue
        }
        .onChange(of: compareVM.db2Path) { _, newValue in
            searchVM.db2Path = newValue
        }
    }

    private var searchTargetLabel: String {
        let has1 = compareVM.db1Path != nil
        let has2 = compareVM.db2Path != nil
        if has1 && has2 { return "DB1 + DB2" }
        if has1 { return "DB1" }
        if has2 { return "DB2" }
        return "DB를 먼저 선택하세요"
    }
}

struct DBDropZone: View {
    let label: String
    let fileName: String?
    let onDrop: (URL) -> Void

    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)

            if let name = fileName {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(name)
                        .font(.caption)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            } else {
                Text("파일을 드래그하거나 클릭하세요")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isTargeted ? Color.accentColor.opacity(0.1) : Color.gray.opacity(0.05))
                .strokeBorder(
                    isTargeted ? Color.accentColor : Color.gray.opacity(0.3),
                    style: StrokeStyle(lineWidth: 1, dash: [5])
                )
        )
        .onTapGesture {
            openFileDialog()
        }
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
    }

    private func openFileDialog() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "db")].compactMap { $0 }
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            onDrop(url)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
            if let data = item as? Data,
               let url = URL(dataRepresentation: data, relativeTo: nil) {
                DispatchQueue.main.async {
                    onDrop(url)
                }
            }
        }
        return true
    }
}
