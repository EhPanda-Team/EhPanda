@testable import AirFeedback
import Foundation
import Testing

struct AirDeviceProofTests {
    static func proof(
        teamID: String?,
        endpoint: String = "http://localhost:9/v1/ingest/crashes",
        in store: ScratchStore = ScratchStore()
    ) throws -> AirDeviceProof {
        let endpoint = try #require(URL(string: endpoint))
        let settings = AirCrashReportSettings(
            appKey: "key",
            endpoint: endpoint,
            userAgent: "Example",
            teamID: teamID,
            bundleID: "example.app",
            defaults: store.defaults,
            redactingText: { $0 }
        )
        return AirDeviceProof(settings: settings, destination: try #require(settings.destination))
    }

    @Test(arguments: [nil, "ABCDE1234", "ABCDE123456"])
    func noTeamIDOrATeamIDOfTheWrongLengthGivesNoHeaders(teamID: String?) async throws {
        #expect(try await Self.proof(teamID: teamID).headers(for: Data("body".utf8)).isEmpty)
    }

    #if targetEnvironment(simulator)
    @Test
    func theSimulatorMakesNoProofEvenWithATeamID() async throws {
        #expect(try await Self.proof(teamID: "ABCDE12345").headers(for: Data("body".utf8)).isEmpty)
    }
    #endif

    @Test
    func anUnknownKeyIsForgottenAndAVerifiedOneIsKept() async throws {
        let store = ScratchStore()
        let proof = try Self.proof(teamID: nil, in: store)
        store.defaults().set("stored-key", forKey: "AirDeviceProof.keyID")
        await proof.handle(status: "verified")
        await proof.handle(status: "unverified")
        await proof.handle(status: nil)
        #expect(store.defaults().string(forKey: "AirDeviceProof.keyID") == "stored-key")
        await proof.handle(status: "unknown-key")
        #expect(store.defaults().string(forKey: "AirDeviceProof.keyID") == nil)
        try store.remove()
    }
}
