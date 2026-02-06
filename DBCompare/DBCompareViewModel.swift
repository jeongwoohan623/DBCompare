//
//  DBCompareViewModel.swift
//  DBCompareApp
//
//  DB 비교 로직 및 상태 관리
//

import Foundation
import SQLite3

class DBCompareViewModel: ObservableObject {
    @Published var db1Path: String?
    @Published var db2Path: String?
    @Published var isComparing = false
    @Published var comparisonResult: ComparisonResult?
    @Published var errorMessage: String?
    
    var canCompare: Bool {
        db1Path != nil && db2Path != nil && !isComparing
    }
    
    func setDB1(path: String) {
        db1Path = path
        comparisonResult = nil
        errorMessage = nil
    }
    
    func setDB2(path: String) {
        db2Path = path
        comparisonResult = nil
        errorMessage = nil
    }
    
    func compareDatabases() {
        guard let db1Path = db1Path, let db2Path = db2Path else { return }
        
        isComparing = true
        errorMessage = nil
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                let result = try self?.performComparison(db1: db1Path, db2: db2Path)
                DispatchQueue.main.async {
                    self?.isComparing = false
                    self?.comparisonResult = result
                }
            } catch {
                DispatchQueue.main.async {
                    self?.isComparing = false
                    self?.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    private func performComparison(db1: String, db2: String) throws -> ComparisonResult {
        let comparator = DBComparator()
        return try comparator.compare(db1Path: db1, db2Path: db2)
    }
}

// 비교 결과 모델
struct ComparisonResult {
    var tableDifferences: [TableDifference] = []
    var wordDifferences: WordDifferences = WordDifferences()
}

struct TableDifference {
    let tableName: String
    let db1Count: Int
    let db2Count: Int
    let onlyInDB1: [String] // 행 데이터를 문자열로 표현
    let onlyInDB2: [String]
}

struct WordDifferences {
    var onlyInDB1: [WordWithCourses] = []
    var onlyInDB2: [WordWithCourses] = []
    var differentCourses: [WordCourseDifference] = []
}

struct WordWithCourses {
    let word: String
    let courses: [String]
}

struct WordCourseDifference {
    let word: String
    let db1Courses: [String]
    let db2Courses: [String]
}
