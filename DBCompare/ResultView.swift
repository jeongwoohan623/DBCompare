//
//  ResultView.swift
//  DBCompareApp
//
//  비교 결과 표시 뷰
//

import SwiftUI

struct ResultView: View {
    @ObservedObject var viewModel: DBCompareViewModel
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let error = viewModel.errorMessage {
                    ErrorView(message: error)
                } else if let result = viewModel.comparisonResult {
                    // 테이블 차이점
                    if !result.tableDifferences.isEmpty {
                        SectionView(title: "📊 테이블 차이점") {
                            ForEach(result.tableDifferences, id: \.tableName) { diff in
                                TableDifferenceView(difference: diff)
                            }
                        }
                    }
                    
                    // 단어 차이점
                    WordDifferencesView(differences: result.wordDifferences)
                } else {
                    EmptyStateView()
                }
            }
            .padding()
        }
    }
}

struct ErrorView: View {
    let message: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(.red)
            Text("오류 발생")
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            Text("비교 결과가 여기에 표시됩니다")
                .font(.headline)
                .foregroundColor(.secondary)
            Text("두 개의 DB 파일을 선택하고 비교를 시작하세요")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SectionView<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
            
            content
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

struct TableDifferenceView: View {
    let difference: TableDifference
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("테이블: \(difference.tableName)")
                    .font(.headline)
                Spacer()
                Text("DB1: \(difference.db1Count)행, DB2: \(difference.db2Count)행")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if !difference.onlyInDB1.isEmpty {
                HStack(alignment: .top) {
                    Text("🔴 DB1에만:")
                        .font(.subheadline)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(difference.onlyInDB1.count)개")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if difference.onlyInDB1.count <= 3 {
                            ForEach(difference.onlyInDB1.prefix(3), id: \.self) { row in
                                Text(row)
                                    .font(.caption)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            
            if !difference.onlyInDB2.isEmpty {
                HStack(alignment: .top) {
                    Text("🔵 DB2에만:")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(difference.onlyInDB2.count)개")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if difference.onlyInDB2.count <= 3 {
                            ForEach(difference.onlyInDB2.prefix(3), id: \.self) { row in
                                Text(row)
                                    .font(.caption)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(8)
    }
}

struct WordDifferencesView: View {
    let differences: WordDifferences
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // DB1에만 있는 단어
            if !differences.onlyInDB1.isEmpty {
                SectionView(title: "🔴 DB1에만 있는 단어 (\(differences.onlyInDB1.count)개)") {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(differences.onlyInDB1, id: \.word) { wordInfo in
                            WordRowView(word: wordInfo.word, courses: wordInfo.courses, color: .red)
                        }
                    }
                }
            }
            
            // DB2에만 있는 단어
            if !differences.onlyInDB2.isEmpty {
                SectionView(title: "🔵 DB2에만 있는 단어 (\(differences.onlyInDB2.count)개)") {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(differences.onlyInDB2, id: \.word) { wordInfo in
                            WordRowView(word: wordInfo.word, courses: wordInfo.courses, color: .blue)
                        }
                    }
                }
            }
            
            // Course가 다른 단어
            if !differences.differentCourses.isEmpty {
                SectionView(title: "🟡 Course가 다른 단어 (\(differences.differentCourses.count)개)") {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(differences.differentCourses, id: \.word) { diff in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(diff.word)
                                    .font(.headline)
                                
                                HStack(alignment: .top, spacing: 16) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("DB1 코스:")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        ForEach(diff.db1Courses, id: \.self) { course in
                                            Text("• \(course)")
                                                .font(.caption)
                                                .foregroundColor(.red)
                                        }
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("DB2 코스:")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        ForEach(diff.db2Courses, id: \.self) { course in
                                            Text("• \(course)")
                                                .font(.caption)
                                                .foregroundColor(.blue)
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(8)
                        }
                    }
                }
            }
            
            if differences.onlyInDB1.isEmpty && differences.onlyInDB2.isEmpty && differences.differentCourses.isEmpty {
                Text("✅ 두 DB의 단어가 동일합니다")
                    .font(.headline)
                    .foregroundColor(.green)
                    .padding()
            }
        }
    }
}

struct WordRowView: View {
    let word: String
    let courses: [String]
    let color: Color
    
    var body: some View {
        HStack(alignment: .top) {
            Text(word)
                .font(.headline)
                .frame(width: 150, alignment: .leading)
            
            if courses.isEmpty {
                Text("(코스 없음)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(courses, id: \.self) { course in
                        Text("• \(course)")
                            .font(.caption)
                            .foregroundColor(color)
                    }
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ResultView(viewModel: DBCompareViewModel())
}
