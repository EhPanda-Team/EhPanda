import Foundation

nonisolated extension AirCrashReports {
    struct Crash: Equatable {
        var occurrenceDate: Date
        var appVersion: String
        var appBuild: String
        var deviceModel: String
        var osVersion: String
        var architecture: String
        var exceptionType: Int?
        var exceptionCode: Int?
        var signal: Int?
        var exceptionName: String?
        var exceptionMessage: String?
        var terminationReason: String?
        var threads: [ScannedThread]
    }

    struct ScannedFrame: Equatable {
        var image: String
        var uuid: UUID
        var offset: UInt64
    }

    struct ScannedThread: Equatable {
        var crashed: Bool
        var frames: [ScannedFrame]
    }
}

nonisolated struct AirCrashReport: Encodable {
    var id: String
    var occurrence: String
    var installID: String
    var app: AirReportApp
    var device: AirReportDevice
    var exception: AirReportException
    var threads: [AirReportThread]
    var images: [AirReportImage]

    enum CodingKeys: String, CodingKey {
        case id
        case occurrence = "occurredAt"
        case installID, app, device, exception, threads, images
    }
}

nonisolated struct AirCrashOperatingSystem {
    var name: String
    var version: String
    var build: String
}

nonisolated struct AirReportApp: Encodable {
    var version: String
    var build: String
    var bundleID: String
}

nonisolated struct AirReportDevice: Encodable {
    var model: String
    var system: String
    var osVersion: String
    var osBuild: String
    var arch: String
    var locale: String

    enum CodingKeys: String, CodingKey {
        case model
        case system = "os"
        case osVersion, osBuild, arch, locale
    }
}

nonisolated struct AirReportException: Encodable {
    var type: Int?
    var code: Int?
    var signal: Int?
    var name: String?
    var message: String?
    var terminationReason: String?

    enum CodingKeys: String, CodingKey {
        case type, code, signal, name, message, terminationReason
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encode(code, forKey: .code)
        try container.encode(signal, forKey: .signal)
        try container.encode(name, forKey: .name)
        try container.encode(message, forKey: .message)
        try container.encode(terminationReason, forKey: .terminationReason)
    }
}

nonisolated struct AirReportThread: Encodable {
    var crashed: Bool
    var frames: [AirReportFrame]
}

nonisolated struct AirReportFrame: Encodable {
    var image: String
    var uuid: UUID
    var offset: UInt64
    var inApp: Bool
    var symbol: String?
    var symbolOffset: UInt64?
}

nonisolated struct AirReportImage: Encodable, Hashable {
    var name: String
    var uuid: UUID
    var inApp: Bool
}
