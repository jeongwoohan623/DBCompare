import Foundation
import SwiftUI

@Observable
final class DBCompareViewModel {
    var db1Path: String?
    var db2Path: String?
    var isComparing = false
    var comparisonResult: ComparisonResponse?
    var errorMessage: String?
    var selectedTable: TableComparison?

    private let bridge = PythonBridge()

    var canCompare: Bool {
        db1Path != nil && db2Path != nil && !isComparing
    }

    var db1FileName: String? {
        db1Path.map { ($0 as NSString).lastPathComponent }
    }

    var db2FileName: String? {
        db2Path.map { ($0 as NSString).lastPathComponent }
    }

    var tablesWithDiffs: [TableComparison] {
        comparisonResult?.tables ?? []
    }

    var summaryText: String {
        guard let tables = comparisonResult?.tables else { return "" }
        let total = tables.count
        let totalAdded = tables.reduce(0) { $0 + $1.addedCount }
        let totalDeleted = tables.reduce(0) { $0 + $1.deletedCount }
        let totalModified = tables.reduce(0) { $0 + $1.modifiedCount }
        return "테이블 \(total)개에서 차이 발견 — 추가 \(totalAdded), 삭제 \(totalDeleted), 수정 \(totalModified)"
    }

    func setDB1(url: URL) {
        db1Path = url.path
        comparisonResult = nil
        errorMessage = nil
        selectedTable = nil
    }

    func setDB2(url: URL) {
        db2Path = url.path
        comparisonResult = nil
        errorMessage = nil
        selectedTable = nil
    }

    func compareDatabases() {
        guard let db1 = db1Path, let db2 = db2Path else { return }
        isComparing = true
        errorMessage = nil
        comparisonResult = nil
        selectedTable = nil

        Task {
            do {
                let result = try await bridge.compare(db1Path: db1, db2Path: db2)
                await MainActor.run {
                    self.isComparing = false
                    if result.success {
                        self.comparisonResult = result
                    } else {
                        self.errorMessage = result.error ?? "알 수 없는 오류"
                    }
                }
            } catch {
                await MainActor.run {
                    self.isComparing = false
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}
