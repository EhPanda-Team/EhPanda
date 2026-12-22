import Foundation
import MetricKit

nonisolated extension AirCrashReports {
    func subscribe() {
        Task.detached(priority: .utility) {
            await self.receiveDiagnosticReports()
        }
    }

    private func receiveDiagnosticReports() async {
        let manager = MetricManager()
        await receive(manager.diagnosticReports, heldBy: manager)
    }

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

    static func threads(in tree: CallStackTree) -> [AirCrashReports.StackThread] {
        tree.callStackThreads.map({ thread in
            var frames: [AirCrashReports.StackFrame] = []
            var waiting = Array(thread.rootFrames.reversed())
            while let frame = waiting.popLast() {
                if let uuid = frame.binaryUUID, let offset = frame.offsetIntoBinaryTextSegment {
                    let image = tree.binaryInfo[uuid]?.name ?? ""
                    frames.append(
                        AirCrashReports.StackFrame(image: image, uuid: uuid, offset: UInt64(clamping: offset))
                    )
                }
                waiting.append(contentsOf: frame.subFrames.reversed())
            }
            return AirCrashReports.StackThread(crashed: thread.threadAttributed ?? false, frames: frames)
        })
    }
}
