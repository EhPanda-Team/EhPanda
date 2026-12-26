import Foundation

nonisolated extension AirCrashReports {
    static let notBeforeKey = "AirCrashReports.notBefore"

    private struct Answer {
        let body: Data
        let response: HTTPURLResponse
    }

    func enqueue(_ json: Data, id: String) {
        guard let folder = settings.folder else { return }
        Self.createIfMissing(folder)
        let stamp = String(UInt64(max(0, settings.now().timeIntervalSince1970 * 1000)))
        let name = String(repeating: "0", count: max(0, 15 - stamp.count)) + stamp + "-" + id + ".json"
        do {
            try json.write(to: folder.appending(path: name, directoryHint: .notDirectory), options: .atomic)
        } catch {
            return
        }
        for file in queued().dropLast(Self.maximumQueued) {
            remove(file)
        }
    }

    func queued() -> [URL] {
        guard let folder = settings.folder else { return [] }
        let names: [String]
        do {
            names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        } catch {
            return []
        }
        return names
            .filter({ $0.hasSuffix(".json") })
            .sorted()
            .map({ folder.appending(path: $0, directoryHint: .notDirectory) })
    }

    func sendPass() async {
        guard let destination = settings.destination else { return }
        if let notBefore = settings.defaults().object(forKey: Self.notBeforeKey) as? Date, notBefore > settings.now() {
            return
        }
        for file in queued() {
            let body: Data
            do {
                body = try Data(contentsOf: file)
            } catch {
                continue
            }
            guard let answer = await post(body, to: destination) else { return }
            switch answer.response.statusCode {
            case 200 ..< 300:
                remove(file)
            case 400 ..< 408, 409 ..< 429, 430 ..< 500:
                settings.reportingRefusal(
                    AirCrashReportRefusal(status: answer.response.statusCode, body: answer.body)
                )
                remove(file)
            case 429:
                holdBack(for: answer.response.value(forHTTPHeaderField: "Retry-After"))
                return
            default:
                continue
            }
        }
    }

    private func post(_ body: Data, to destination: AirCrashReportDestination) async -> Answer? {
        var request = AirRequest.post(
            to: destination.endpoint, appKey: destination.appKey, userAgent: settings.userAgent
        )
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        do {
            let (answer, response) = try await settings.session.upload(for: request, from: body)
            return (response as? HTTPURLResponse).map({ Answer(body: answer, response: $0) })
        } catch {
            return nil
        }
    }

    private func holdBack(for retryAfter: String?) {
        let seconds = retryAfter.flatMap({ Int($0) }) ?? 60
        let wait = TimeInterval(min(max(seconds, 1), 86_400))
        settings.defaults().set(settings.now().addingTimeInterval(wait), forKey: Self.notBeforeKey)
    }

    private func remove(_ file: URL) {
        do {
            try FileManager.default.removeItem(at: file)
        } catch {
            return
        }
    }

    private static func createIfMissing(_ folder: URL) {
        guard !FileManager.default.fileExists(atPath: folder.path) else { return }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var excluded = folder
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try excluded.setResourceValues(values)
        } catch {
            return
        }
    }
}
