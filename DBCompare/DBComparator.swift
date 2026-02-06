//
//  DBComparator.swift
//  DBCompareApp
//
//  SQLite DB 비교 로직
//

import Foundation
import SQLite3

class DBComparator {
    
    func compare(db1Path: String, db2Path: String) throws -> ComparisonResult {
        var result = ComparisonResult()
        
        guard let db1 = openDatabase(path: db1Path),
              let db2 = openDatabase(path: db2Path) else {
            throw NSError(domain: "DBComparator", code: 1, userInfo: [NSLocalizedDescriptionKey: "DB 파일을 열 수 없습니다"])
        }
        defer {
            sqlite3_close(db1)
            sqlite3_close(db2)
        }
        
        // 테이블 목록 가져오기
        let tables1 = try getTableNames(db: db1)
        let tables2 = try getTableNames(db: db2)
        let commonTables = Set(tables1).intersection(Set(tables2))
        
        // 각 테이블 비교
        for table in commonTables {
            if table == "android_metadata" { continue }
            
            let diff = try compareTable(db1: db1, db2: db2, tableName: table)
            if diff.db1Count != diff.db2Count || !diff.onlyInDB1.isEmpty || !diff.onlyInDB2.isEmpty {
                result.tableDifferences.append(diff)
            }
        }
        
        // 단어 차이점 분석
        result.wordDifferences = try compareWords(db1: db1, db2: db2)
        
        return result
    }
    
    private func openDatabase(path: String) -> OpaquePointer? {
        var db: OpaquePointer?
        if sqlite3_open(path, &db) == SQLITE_OK {
            return db
        }
        return nil
    }
    
    private func getTableNames(db: OpaquePointer) throws -> [String] {
        var tables: [String] = []
        let query = "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                if let cString = sqlite3_column_text(statement, 0) {
                    tables.append(String(cString: cString))
                }
            }
        }
        sqlite3_finalize(statement)
        return tables
    }
    
    private func compareTable(db1: OpaquePointer, db2: OpaquePointer, tableName: String) throws -> TableDifference {
        let data1 = try getAllRows(db: db1, table: tableName)
        let data2 = try getAllRows(db: db2, table: tableName)
        
        let set1 = Set(data1.map { $0.joined(separator: "|") })
        let set2 = Set(data2.map { $0.joined(separator: "|") })
        
        let onlyInDB1 = Array(set1.subtracting(set2))
        let onlyInDB2 = Array(set2.subtracting(set1))
        
        return TableDifference(
            tableName: tableName,
            db1Count: data1.count,
            db2Count: data2.count,
            onlyInDB1: onlyInDB1,
            onlyInDB2: onlyInDB2
        )
    }
    
    private func getAllRows(db: OpaquePointer, table: String) throws -> [[String]] {
        var rows: [[String]] = []
        let query = "SELECT * FROM \(table)"
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let columnCount = sqlite3_column_count(statement)
            
            while sqlite3_step(statement) == SQLITE_ROW {
                var row: [String] = []
                for i in 0..<Int(columnCount) {
                    if let cString = sqlite3_column_text(statement, Int32(i)) {
                        row.append(String(cString: cString))
                    } else {
                        row.append("")
                    }
                }
                rows.append(row)
            }
        } else {
            let error = String(cString: sqlite3_errmsg(db))
            throw NSError(domain: "DBComparator", code: 2, userInfo: [NSLocalizedDescriptionKey: "쿼리 실행 실패: \(error)"])
        }
        
        sqlite3_finalize(statement)
        return rows
    }
    
    private func compareWords(db1: OpaquePointer, db2: OpaquePointer) throws -> WordDifferences {
        let mapping1 = try getWordCourseMapping(db: db1)
        let mapping2 = try getWordCourseMapping(db: db2)
        
        var differences = WordDifferences()
        
        // DB1에만 있는 단어
        for (word, courses) in mapping1 {
            if mapping2[word] == nil {
                differences.onlyInDB1.append(WordWithCourses(word: word, courses: courses))
            }
        }
        
        // DB2에만 있는 단어
        for (word, courses) in mapping2 {
            if mapping1[word] == nil {
                differences.onlyInDB2.append(WordWithCourses(word: word, courses: courses))
            }
        }
        
        // 공통 단어 중 course가 다른 경우
        for (word, courses1) in mapping1 {
            if let courses2 = mapping2[word] {
                let set1 = Set(courses1)
                let set2 = Set(courses2)
                if set1 != set2 {
                    differences.differentCourses.append(WordCourseDifference(
                        word: word,
                        db1Courses: courses1,
                        db2Courses: courses2
                    ))
                }
            }
        }
        
        // 정렬
        differences.onlyInDB1.sort { $0.word < $1.word }
        differences.onlyInDB2.sort { $0.word < $1.word }
        differences.differentCourses.sort { $0.word < $1.word }
        
        return differences
    }
    
    private func getWordCourseMapping(db: OpaquePointer) throws -> [String: [String]] {
        var mapping: [String: Set<String>] = [:]
        
        // 방법 1: tbl_word_advanced를 통한 매핑
        let query1 = """
        SELECT DISTINCT wm.wm_word_nm, ci.ci_course_nm
        FROM tbl_word_mas wm
        JOIN tbl_word_advanced wa ON wm.wm_word_cd = wa.wa_word_cd
        JOIN tbl_course_info ci ON wa.wa_course_cd = ci.ci_course_cd
        """
        
        try executeQuery(db: db, query: query1) { word, course in
            if !word.isEmpty {
                if mapping[word] == nil {
                    mapping[word] = Set<String>()
                }
                mapping[word]?.insert(course)
            }
        }
        
        // 방법 2: tbl_studyword_lnk를 통한 매핑
        let query2 = """
        SELECT DISTINCT wm.wm_word_nm, ci.ci_course_nm
        FROM tbl_word_mas wm
        JOIN tbl_studyword_lnk sw ON wm.wm_word_cd = sw.sw_word_cd
        JOIN tbl_study_mas sm ON sw.sw_study_cd = sm.sm_study_cd
        JOIN tbl_course_info ci ON sm.sm_course_cd = ci.ci_course_cd
        """
        
        try executeQuery(db: db, query: query2) { word, course in
            if !word.isEmpty {
                if mapping[word] == nil {
                    mapping[word] = Set<String>()
                }
                mapping[word]?.insert(course)
            }
        }
        
        // Set을 Array로 변환하고 정렬
        return mapping.mapValues { Array($0).sorted() }
    }
    
    private func executeQuery(db: OpaquePointer, query: String, handler: (String, String) -> Void) throws {
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                let word = String(cString: sqlite3_column_text(statement, 0) ?? "")
                let course = String(cString: sqlite3_column_text(statement, 1) ?? "")
                handler(word, course)
            }
        } else {
            let error = String(cString: sqlite3_errmsg(db))
            throw NSError(domain: "DBComparator", code: 3, userInfo: [NSLocalizedDescriptionKey: "쿼리 실행 실패: \(error)"])
        }
        
        sqlite3_finalize(statement)
    }
}
