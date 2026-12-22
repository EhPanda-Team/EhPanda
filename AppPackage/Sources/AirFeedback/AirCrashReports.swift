import Foundation
import Synchronization

public nonisolated enum AirCrashReporting {
    private static let running = Mutex<AirCrashReports?>(nil)

    public static func start(_ settings: AirCrashReportSettings) {
        guard settings.destination != nil else { return }
        let started = running.withLock { running -> AirCrashReports? in
            guard running == nil else { return nil }
            running = AirCrashReports(settings: settings)
            return running
        }
        started?.subscribe()
        started?.sendQueued()
    }
}

nonisolated final class AirCrashReports: NSObject, Sendable {
    static let maximumQueued = 20
    static let maximumBody = 500_000

    let settings: AirCrashReportSettings
    private let sending = Mutex(Sending())
    private let identity = Mutex(())

    private struct Sending {
        var isRunning = false
        var isRequestedAgain = false
    }

    init(settings: AirCrashReportSettings) {
        self.settings = settings
        super.init()
    }

    func receive(_ crashes: [Crash]) {
        guard !crashes.isEmpty else { return }
        for body in Self.bodies(of: crashes, installID: installID(), settings: settings) {
            enqueue(body.json, id: body.id)
        }
        sendQueued()
    }

    func installID() -> String {
        identity.withLock { _ in
            let key = "AirCrashReports.installID"
            let defaults = settings.defaults()
            if let id = defaults.string(forKey: key), UUID(uuidString: id) != nil { return id }
            let id = UUID().uuidString.lowercased()
            defaults.set(id, forKey: key)
            return id
        }
    }

    func sendQueued() {
        let isFirst = sending.withLock { sending in
            if sending.isRunning { sending.isRequestedAgain = true }
            defer { sending.isRunning = true }
            return !sending.isRunning
        }
        guard isFirst else { return }
        Task.detached(priority: .utility) {
            while true {
                await self.sendPass()
                let isRequestedAgain = self.sending.withLock { sending in
                    defer { sending.isRequestedAgain = false }
                    sending.isRunning = sending.isRequestedAgain
                    return sending.isRequestedAgain
                }
                if !isRequestedAgain { return }
            }
        }
    }
}
