import Foundation

nonisolated extension AirCrashReports {
    static let notBeforeKey = "AirCrashReports.notBefore"

    func enqueue(_ json: Data, id: String) {
        guard let folder = settings.folder else { return }
        Self.createIfMissing(folder)
        let stamp = String(UInt64(max(0, Date().timeIntervalSince1970 * 1000)))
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
        if let notBefore = settings.defaults().object(forKey: Self.notBeforeKey) as? Date, notBefore > Date() {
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
            switch answer.statusCode {
            case 200 ..< 300, 400 ..< 408, 409 ..< 429, 430 ..< 500:
                remove(file)
            case 429:
                holdBack(for: answer.value(forHTTPHeaderField: "Retry-After"))
                return
            default:
                continue
            }
        }
    }

    private func post(_ body: Data, to destination: AirCrashReportDestination) async -> HTTPURLResponse? {
        var request = AirRequest.post(
            to: destination.endpoint, appKey: destination.appKey, userAgent: settings.userAgent
        )
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let deviceProof = AirDeviceProof(settings: settings, destination: destination)
        let proofHeaders = await deviceProof.headers(for: body)
        for (name, value) in proofHeaders {
            request.setValue(value, forHTTPHeaderField: name)
        }
        let answer: HTTPURLResponse?
        do {
            answer = try await settings.session.upload(for: request, from: body).1 as? HTTPURLResponse
        } catch {
            return nil
        }
        if let answer, !proofHeaders.isEmpty {
            await deviceProof.handle(status: answer.value(forHTTPHeaderField: "X-Attest-Status"))
        }
        return answer
    }

    private func holdBack(for retryAfter: String?) {
        let seconds = retryAfter.flatMap({ Int($0) }) ?? 60
        let wait = TimeInterval(min(max(seconds, 1), 86_400))
        settings.defaults().set(Date().addingTimeInterval(wait), forKey: Self.notBeforeKey)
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
