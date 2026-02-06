import Foundation
import SwiftUI

@Observable
final class WordSearchViewModel {
    var searchText = ""
    var db1Path: String?
    var db2Path: String?
    var isSearching = false
    var searchResults: [SearchResultEntry] = []
    var selectedEntry: SearchResultEntry?
    var errorMessage: String?

    private let bridge = PythonBridge()

    var canSearch: Bool {
        (db1Path != nil || db2Path != nil) && !searchText.isEmpty && !isSearching
    }

    func search() {
        guard !searchText.isEmpty else { return }
        let paths: [(String, String)] = [
            (db1Path, "DB1"),
            (db2Path, "DB2"),
        ].compactMap { path, label in
            guard let p = path else { return nil }
            return (p, label)
        }
        guard !paths.isEmpty else { return }

        isSearching = true
        errorMessage = nil
        searchResults = []
        selectedEntry = nil

        let query = searchText

        Task {
            var allEntries: [SearchResultEntry] = []
            var firstError: String?

            for (path, label) in paths {
                do {
                    let result = try await bridge.search(dbPath: path, word: query)
                    if result.success, let results = result.results {
                        let entries = results.map { SearchResultEntry(dbLabel: label, dbPath: path, word: $0) }
                        allEntries.append(contentsOf: entries)
                    } else if let err = result.error, firstError == nil {
                        firstError = "[\(label)] \(err)"
                    }
                } catch {
                    if firstError == nil {
                        firstError = "[\(label)] \(error.localizedDescription)"
                    }
                }
            }

            await MainActor.run {
                self.isSearching = false
                self.searchResults = allEntries
                if allEntries.isEmpty, let err = firstError {
                    self.errorMessage = err
                }
            }
        }
    }
}
