import Foundation
import MetricKit

nonisolated extension AirCrashReports: MXMetricManagerSubscriber {
    func subscribe() {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            Task.detached(priority: .utility) {
                await self.receiveDiagnosticReports()
            }
        } else {
            MXMetricManager.shared.add(self)
        }
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        receive(
            payloads.flatMap({ payload in
                (payload.crashDiagnostics ?? []).map({ Crash($0, payloadEnd: payload.timeStampEnd) })
            })
        )
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    private func receiveDiagnosticReports() async {
        let manager = MetricManager()
        await receive(manager.diagnosticReports, heldBy: manager)
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    func receive(_ reports: some AsyncSequence<DiagnosticReport, Never>, heldBy manager: AnyObject) async {
        for await report in reports {
            if let crash = Crash(report) {
                receive([crash])
            }
        }
        withExtendedLifetime(manager) {}
    }
}

nonisolated extension AirCrashReports.Crash {
    init(_ crash: MXCrashDiagnostic, payloadEnd: Date) {
        let meta = crash.metaData
        self.init(
            occurrenceDate: payloadEnd,
            appVersion: crash.applicationVersion,
            appBuild: meta.applicationBuildVersion,
            deviceModel: meta.deviceType,
            osVersion: meta.osVersion,
            architecture: meta.platformArchitecture,
            exceptionType: crash.exceptionType.map({ Int(truncatingIfNeeded: $0.int64Value) }),
            exceptionCode: crash.exceptionCode.map({ Int(truncatingIfNeeded: $0.int64Value) }),
            signal: crash.signal.map({ Int(truncatingIfNeeded: $0.int64Value) }),
            exceptionName: crash.exceptionReason?.exceptionName,
            exceptionMessage: crash.exceptionReason?.composedMessage,
            terminationReason: crash.terminationReason,
            threads: AirCallStackScanner.threads(in: crash.callStackTree.jsonRepresentation()) ?? []
        )
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    init?(_ report: DiagnosticReport) {
        guard case let .crash(crash) = report.result else { return nil }
        let environment = report.environment
        let system = environment.osVersion
        self.init(
            occurrenceDate: report.timeRange.end,
            appVersion: environment.applicationVersion,
            appBuild: environment.applicationBuildVersion,
            deviceModel: environment.deviceType,
            osVersion: "\(system.platform) \(system.number) (\(system.buildNumber))",
            architecture: environment.platformArchitecture,
            exceptionType: crash.exceptionType,
            exceptionCode: crash.exceptionCode.map({ Int(truncatingIfNeeded: $0) }),
            signal: crash.signal,
            exceptionName: crash.exceptionReason?.exceptionName,
            exceptionMessage: crash.exceptionReason?.composedMessage,
            terminationReason: crash.terminationReason?.rawValue,
            threads: Self.threads(in: crash.callStackTree)
        )
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    static func threads(in tree: CallStackTree) -> [AirCrashReports.ScannedThread] {
        tree.callStackThreads.map({ thread in
            var frames: [AirCrashReports.ScannedFrame] = []
            var waiting = Array(thread.rootFrames.reversed())
            while let frame = waiting.popLast() {
                if let uuid = frame.binaryUUID, let offset = frame.offsetIntoBinaryTextSegment {
                    let image = tree.binaryInfo[uuid]?.name ?? ""
                    frames.append(
                        AirCrashReports.ScannedFrame(image: image, uuid: uuid, offset: UInt64(clamping: offset))
                    )
                }
                waiting.append(contentsOf: frame.subFrames.reversed())
            }
            return AirCrashReports.ScannedThread(crashed: thread.threadAttributed ?? false, frames: frames)
        })
    }
}
