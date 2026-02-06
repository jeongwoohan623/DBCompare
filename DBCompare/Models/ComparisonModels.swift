import Foundation

nonisolated struct ComparisonResponse: Codable, Sendable {
    let success: Bool
    let error: String?
    let tables: [TableComparison]?
}

nonisolated struct TableComparison: Codable, Identifiable, Sendable {
    var id: String { tableName }

    let tableName: String
    let db1RowCount: Int
    let db2RowCount: Int
    let addedCount: Int
    let deletedCount: Int
    let modifiedCount: Int
    let truncated: Bool
    let columns: [String]
    let primaryKey: String?
    let added: [[String: String]]
    let deleted: [[String: String]]
    let modified: [ModifiedRow]

    enum CodingKeys: String, CodingKey {
        case tableName = "table_name"
        case db1RowCount = "db1_row_count"
        case db2RowCount = "db2_row_count"
        case addedCount = "added_count"
        case deletedCount = "deleted_count"
        case modifiedCount = "modified_count"
        case truncated
        case columns
        case primaryKey = "primary_key"
        case added
        case deleted
        case modified
    }

    var totalDiffCount: Int {
        addedCount + deletedCount + modifiedCount
    }
}

nonisolated struct ModifiedRow: Codable, Identifiable, Sendable {
    var id: String { primaryKeyValue }

    let primaryKeyValue: String
    let db1Row: [String: String]
    let db2Row: [String: String]
    let changedColumns: [String]

    enum CodingKeys: String, CodingKey {
        case primaryKeyValue = "primary_key_value"
        case db1Row = "db1_row"
        case db2Row = "db2_row"
        case changedColumns = "changed_columns"
    }
}
