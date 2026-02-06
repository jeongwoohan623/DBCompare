import Foundation

nonisolated struct WordSearchResponse: Codable, Sendable {
    let success: Bool
    let error: String?
    let results: [WordResult]?
    let errors: [String]?
}

nonisolated struct WordResult: Codable, Sendable {
    let wordCd: String
    let wordNm: String
    let wordPos: String
    let wordMean: String
    let wordPhonetic: String
    let relatedTables: [String: RelatedTableData]?

    enum CodingKeys: String, CodingKey {
        case wordCd = "word_cd"
        case wordNm = "word_nm"
        case wordPos = "word_pos"
        case wordMean = "word_mean"
        case wordPhonetic = "word_phonetic"
        case relatedTables = "related_tables"
    }
}

/// DB 출처를 포함한 검색 결과 래퍼
nonisolated struct SearchResultEntry: Identifiable, Sendable {
    let id = UUID()
    let dbLabel: String
    let dbPath: String
    let word: WordResult
}

/// 연관 테이블 데이터 (search, lookup 공용)
nonisolated struct RelatedTableData: Codable, Sendable {
    let matchColumn: String
    let columns: [String]
    let rows: [[String: String]]

    enum CodingKeys: String, CodingKey {
        case matchColumn = "match_column"
        case columns
        case rows
    }
}

/// lookup 응답
nonisolated struct LookupResponse: Codable, Sendable {
    let success: Bool
    let error: String?
    let pkValue: String?
    let db1: [String: RelatedTableData]?
    let db2: [String: RelatedTableData]?

    enum CodingKeys: String, CodingKey {
        case success, error
        case pkValue = "pk_value"
        case db1, db2
    }
}
