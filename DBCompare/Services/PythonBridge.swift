import Foundation

nonisolated enum PythonBridgeError: LocalizedError, Sendable {
    case scriptNotFound
    case pythonNotFound
    case executionFailed(String)
    case decodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .scriptNotFound:
            return "Python 스크립트를 찾을 수 없습니다"
        case .pythonNotFound:
            return "python3를 찾을 수 없습니다"
        case .executionFailed(let msg):
            return "실행 실패: \(msg)"
        case .decodingFailed(let msg):
            return "JSON 디코딩 실패: \(msg)"
        }
    }
}

actor PythonBridge {

    private func scriptPath() -> String? {
        if let path = Bundle.main.path(forResource: "db_comparator", ofType: "py") {
            return path
        }
        let devPath = Bundle.main.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Scripts/db_comparator.py")
            .path
        if FileManager.default.fileExists(atPath: devPath) {
            return devPath
        }
        let cwd = FileManager.default.currentDirectoryPath
        let cwdPath = (cwd as NSString).appendingPathComponent("Scripts/db_comparator.py")
        if FileManager.default.fileExists(atPath: cwdPath) {
            return cwdPath
        }
        return nil
    }

    private func pythonPath() -> String {
        let candidates = [
            "/usr/bin/python3",
            "/usr/local/bin/python3",
            "/opt/homebrew/bin/python3",
        ]
        for path in candidates {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        return "python3"
    }

    private func runScript(arguments: [String]) async throws -> Data {
        guard let script = scriptPath() else {
            throw PythonBridgeError.scriptNotFound
        }

        let python = pythonPath()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: python)
        process.arguments = [script] + arguments

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        try process.run()

        let outputData = stdout.fileHandleForReading.readDataToEndOfFile()
        let errorData = stderr.fileHandleForReading.readDataToEndOfFile()

        process.waitUntilExit()

        if process.terminationStatus != 0 {
            let errorStr = String(data: errorData, encoding: .utf8) ?? "알 수 없는 오류"
            if !outputData.isEmpty,
               let jsonObj = try? JSONSerialization.jsonObject(with: outputData) as? [String: Any],
               let errorMsg = jsonObj["error"] as? String {
                throw PythonBridgeError.executionFailed(errorMsg)
            }
            throw PythonBridgeError.executionFailed(errorStr)
        }

        return outputData
    }

    func compare(db1Path: String, db2Path: String) async throws -> ComparisonResponse {
        let data = try await runScript(arguments: ["compare", db1Path, db2Path])
        do {
            return try JSONDecoder().decode(ComparisonResponse.self, from: data)
        } catch {
            let raw = String(data: data, encoding: .utf8) ?? "<binary>"
            throw PythonBridgeError.decodingFailed("\(error.localizedDescription)\nRaw: \(raw.prefix(500))")
        }
    }

    func search(dbPath: String, word: String) async throws -> WordSearchResponse {
        let data = try await runScript(arguments: ["search", dbPath, word])
        do {
            return try JSONDecoder().decode(WordSearchResponse.self, from: data)
        } catch {
            let raw = String(data: data, encoding: .utf8) ?? "<binary>"
            throw PythonBridgeError.decodingFailed("\(error.localizedDescription)\nRaw: \(raw.prefix(500))")
        }
    }

    func lookup(db1Path: String, db2Path: String, pkValue: String) async throws -> LookupResponse {
        let data = try await runScript(arguments: ["lookup", db1Path, db2Path, pkValue])
        do {
            return try JSONDecoder().decode(LookupResponse.self, from: data)
        } catch {
            let raw = String(data: data, encoding: .utf8) ?? "<binary>"
            throw PythonBridgeError.decodingFailed("\(error.localizedDescription)\nRaw: \(raw.prefix(500))")
        }
    }
}
