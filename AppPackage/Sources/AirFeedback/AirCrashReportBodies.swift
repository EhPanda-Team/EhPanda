import Foundation

nonisolated extension AirCrashReports {
    struct Body {
        var id: String
        var json: Data
    }

    static func bodies(of crashes: [Crash], installID: String, settings: AirCrashReportSettings) -> [Body] {
        let loaded = LoadedImages()
        var reports = crashes
            .map({ report(of: $0, installID: installID, loaded: loaded, settings: settings) })
            .filter({ !$0.threads.isEmpty })
        var keys = Set<AirSystemSymbolKey>()
        for report in reports {
            for thread in report.threads {
                for frame in thread.frames where !frame.inApp {
                    keys.insert(AirSystemSymbolKey(uuid: frame.uuid, offset: frame.offset))
                }
            }
        }
        let symbols = SystemSymbols.resolve(keys, in: loaded)
        for reportIndex in reports.indices {
            for threadIndex in reports[reportIndex].threads.indices {
                for frameIndex in reports[reportIndex].threads[threadIndex].frames.indices {
                    let frame = reports[reportIndex].threads[threadIndex].frames[frameIndex]
                    let key = AirSystemSymbolKey(uuid: frame.uuid, offset: frame.offset)
                    guard !frame.inApp, let symbol = symbols[key] else { continue }
                    reports[reportIndex].threads[threadIndex].frames[frameIndex].symbol = symbol.name
                    reports[reportIndex].threads[threadIndex].frames[frameIndex].symbolOffset = symbol.offset
                }
            }
        }
        return reports.compactMap({ report in
            encoded(report).map({ Body(id: report.id, json: $0) })
        })
    }

    static func report(
        of crash: Crash, installID: String, loaded: LoadedImages, settings: AirCrashReportSettings
    ) -> AirCrashReport {
        let system = operatingSystem(crash.osVersion, model: crash.deviceModel)
        let threads = threads(crash.threads, loaded: loaded)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        func cleaned(_ text: String?, _ length: Int) -> String? {
            text.map(settings.redactingText).flatMap({ $0.isEmpty ? nil : String($0.prefix(length)) })
        }
        return AirCrashReport(
            id: UUID().uuidString.lowercased(),
            occurrence: formatter.string(from: min(crash.occurrenceDate, Date())),
            installID: installID,
            app: AirReportApp(
                version: crash.appVersion, build: crash.appBuild, bundleID: settings.bundleID
            ),
            device: AirReportDevice(
                model: crash.deviceModel,
                system: system.name,
                osVersion: system.version,
                osBuild: system.build,
                arch: crash.architecture,
                locale: Locale.current.identifier
            ),
            exception: AirReportException(
                type: crash.exceptionType,
                code: crash.exceptionCode,
                signal: crash.signal,
                name: cleaned(crash.exceptionName, 256),
                message: cleaned(crash.exceptionMessage, 1024),
                terminationReason: cleaned(crash.terminationReason, 512)
            ),
            threads: threads,
            images: images(of: threads)
        )
    }

    static func threads(_ scanned: [ScannedThread], loaded: LoadedImages) -> [AirReportThread] {
        var scanned = scanned.filter({ !$0.frames.isEmpty })
        if let crashed = scanned.firstIndex(where: \.crashed) {
            scanned.insert(scanned.remove(at: crashed), at: 0)
        }
        let hasCrashed = scanned.first?.crashed == true
        var inApp: [UUID: Bool] = [:]
        return scanned.prefix(64).enumerated().map({ index, thread in
            let isCrashed = index == 0 && hasCrashed
            let frames = thread.frames.prefix(isCrashed ? 256 : 64).map({ frame in
                let image = frame.image.isEmpty ? "???" : frame.image
                let own = inApp[frame.uuid] ?? loaded.isInApp(image: image, uuid: frame.uuid)
                inApp[frame.uuid] = own
                return AirReportFrame(image: image, uuid: frame.uuid, offset: frame.offset, inApp: own)
            })
            return AirReportThread(crashed: isCrashed, frames: frames)
        })
    }

    static func images(of threads: [AirReportThread]) -> [AirReportImage] {
        var seen = Set<AirReportImage>()
        var images: [AirReportImage] = []
        for frame in threads.lazy.flatMap(\.frames) {
            let image = AirReportImage(name: frame.image, uuid: frame.uuid, inApp: frame.inApp)
            if seen.insert(image).inserted { images.append(image) }
        }
        return images
    }

    static func encoded(_ report: AirCrashReport) -> Data? {
        var report = report
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        while true {
            let json: Data
            do {
                json = try encoder.encode(report)
            } catch {
                return nil
            }
            let frames = report.threads.reduce(0, { $0 + $1.frames.count })
            guard json.count > maximumBody, frames > 1 else { return json }
            if report.threads.count > 1 {
                report.threads.removeLast(max(1, (report.threads.count - 1) / 4))
            } else if var thread = report.threads.popLast() {
                thread.frames.removeLast(max(1, frames / 4))
                report.threads = [thread]
            }
            report.images = images(of: report.threads)
        }
    }

    static func operatingSystem(_ text: String, model: String) -> AirCrashOperatingSystem {
        var head = Substring(text)
        var build = ""
        if let open = text.lastIndex(of: "("), let close = text.lastIndex(of: ")"), open < close {
            build = text[text.index(after: open) ..< close].trimmingCharacters(in: .whitespaces)
            if build.hasPrefix("Build ") { build.removeFirst(6) }
            head = text[..<open]
        }
        let words = head.split(separator: " ")
        let versionIndex = words.lastIndex(where: { word in
            word.first?.isNumber == true && word.allSatisfy({ $0.isNumber || $0 == "." })
        })
        let version = versionIndex.map({ String(words[$0]) }) ?? ""
        let name = words[..<(versionIndex ?? words.endIndex)].joined(separator: " ")
        func system(_ name: String) -> AirCrashOperatingSystem {
            AirCrashOperatingSystem(name: name, version: version, build: build)
        }
        switch name.lowercased() {
        case "iphone os", "ios": return system(model.hasPrefix("iPad") ? "iPadOS" : "iOS")
        case "ipados": return system("iPadOS")
        case "macos", "mac os x", "mac os", "os x": return system("macOS")
        case "xros", "visionos": return system("visionOS")
        case "tvos": return system("tvOS")
        case "watchos": return system("watchOS")
        case "", "version": return system(thisPlatform)
        default: return system(name)
        }
    }

    private static var thisPlatform: String {
        #if os(macOS)
        "macOS"
        #elseif os(visionOS)
        "visionOS"
        #else
        "iOS"
        #endif
    }
}
