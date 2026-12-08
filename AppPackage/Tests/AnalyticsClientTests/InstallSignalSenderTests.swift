@testable import AnalyticsClient
import AppModels
import ComposableArchitecture
import CryptoKit
import Foundation
import Sharing
import Testing
import TestingSupport

// D-06b and D-06c as tests: the one install signal Minimal sends by hand is one request in the SDK's wire
// format, with seven fields and a payload of exactly five keys (the channel and the four system-version
// parameters), sent once per install, and never again once the SDK path has sent it. JSON is checked by key
// set, decoded through `JSONSerialization`, so a field added to the request fails here rather than shipping.
//
// Each case's `@Shared(.installSignal)` lives in the case's own suite from `.isolatedAppStorage`, so the
// cases run in parallel; a "relaunch" is a new sender over the same suite.
@Suite(.isolatedAppStorage)
struct InstallSignalSenderTests {
    private static let appID = "TEST-APP-ID"
    private static let salt = "test-salt"
    private static let bodyKeys: Set<String> = [
        "appID", "clientUser", "isTestMode", "payload", "receivedAt", "sessionID", "type"
    ]
    /// The whole payload of the hand-built request: the channel and the system version in the SDK's four
    /// spellings, and no other device field.
    private static let payloadKeys: Set<String> = [
        "App.distributionChannel", "majorMinorSystemVersion", "majorSystemVersion",
        "TelemetryDeck.Device.systemMajorMinorVersion", "TelemetryDeck.Device.systemMajorVersion"
    ]

    // MARK: The request

    @Test(arguments: DistributionChannel.allCases)
    func theFirstSendIsOneRequestInTheSDKWireFormat(channel: DistributionChannel) async throws {
        let harness = Harness(responses: [.status(200)], channel: channel)

        await harness.sender.ensureSent()

        let request = try #require(harness.transport.requests.value.first)
        #expect(harness.transport.requests.value.count == 1)
        #expect(request.url?.absoluteString == "https://nom.telemetrydeck.com/v2/")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(request.allHTTPHeaderFields?.keys.sorted() == ["Content-Type"])

        let object = try Self.onlyObject(in: request)
        #expect(Set(object.keys) == Self.bodyKeys)
        #expect(object["type"] as? String == "App.installed")
        #expect(object["appID"] as? String == Self.appID)
        #expect(object["isTestMode"] as? String == "true")

        let payload = try #require(object["payload"] as? [String: String])
        #expect(Set(payload.keys) == Self.payloadKeys)
        #expect(payload["App.distributionChannel"] as? String == channel.rawValue)
        #expect(payload["majorMinorSystemVersion"] == "iOS 27.2")
        #expect(payload["majorSystemVersion"] == "iOS 27")
        #expect(payload["TelemetryDeck.Device.systemMajorMinorVersion"] == "iOS 27.2")
        #expect(payload["TelemetryDeck.Device.systemMajorVersion"] == "iOS 27")

        // The SDK's hash: lowercase SHA-256 hex of the identifier followed by the salt. The first
        // generated UUID is the user identifier, the second the session.
        let clientUser = try #require(object["clientUser"] as? String)
        #expect(clientUser == Self.sha256Hex(Harness.uuid(0).uuidString + Self.salt))
        #expect(clientUser.wholeMatch(of: #/[0-9a-f]{64}/#) != nil)
        #expect(object["sessionID"] as? String == Harness.uuid(1).uuidString)

        let receivedDate = try #require(object["receivedAt"] as? String)
        #expect(receivedDate == "2026-01-02T03:04:05+0000")
        #expect(receivedDate.wholeMatch(of: #/\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\+0000/#) != nil)

        #expect(harness.state == InstallSignalState(settled: true, clientUser: nil))
    }

    // MARK: The payload

    @Test
    func theSystemVersionIsReadOnceForARequestAndItsRetries() async throws {
        let harness = Harness(responses: [.status(500), .status(200)])

        await harness.sender.ensureSent()

        #expect(harness.systemVersionReads.value == 1)
        let requests = harness.transport.requests.value
        #expect(requests.count == 2)
        let payloads = try requests.map({ try Self.onlyObject(in: $0)["payload"] as? [String: String] })
        #expect(payloads.first == payloads.last)
    }

    @Test
    func aDeviceFieldBeyondTheFourVersionKeysNeverReachesTheRequest() async throws {
        var extra = Harness.fixedSystemVersion
        extra["modelName"] = "iPhone17,1"
        extra["TelemetryDeck.Device.systemVersion"] = "iOS 27.2.1"
        extra["locale"] = "en_US"
        let harness = Harness(responses: [.status(200)], systemVersion: extra)

        await harness.sender.ensureSent()

        let request = try #require(harness.transport.requests.value.first)
        let payload = try #require(try Self.onlyObject(in: request)["payload"] as? [String: String])
        #expect(Set(payload.keys) == Self.payloadKeys)
    }

    @Test
    func theChannelWinsOverASystemVersionParameterOfTheSameName() {
        var systemVersion = Harness.fixedSystemVersion
        systemVersion["App.distributionChannel"] = "other"
        let payload = InstallSignalSender.payload(channel: .github, systemVersion: systemVersion)

        #expect(payload["App.distributionChannel"] == "github")
    }

    // MARK: Once per install

    @Test
    func aSecondSendOnTheSameSenderMakesNoRequest() async {
        let harness = Harness(responses: [.status(200), .status(200)])

        await harness.sender.ensureSent()
        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 1)
    }

    @Test
    func aRelaunchOverTheSameStorageMakesNoRequest() async {
        let harness = Harness(responses: [.status(200), .status(200)])
        await harness.sender.ensureSent()

        let relaunched = harness.relaunched()
        await relaunched.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 1)
        #expect(relaunched.transport.requests.value.isEmpty)
    }

    // The SDK path (Basic and Full) settles the install under the SDK's user; the hand-built path then
    // never posts, so one install is never counted twice.
    @Test
    func aSendAfterTheSDKPathClaimedTheInstallMakesNoRequest() async {
        let harness = Harness(responses: [.status(200)])

        #expect(InstallSignalSender.claimForSDK())
        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.isEmpty)
        #expect(harness.state == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func theSDKPathClaimsTheInstallOnceAndClearsTheRandomUser() {
        setInstallState(InstallSignalState(settled: false, clientUser: "left-by-a-minimal-attempt"))

        let first = InstallSignalSender.claimForSDK()
        let second = InstallSignalSender.claimForSDK()

        #expect(first)
        #expect(!second)
        #expect(installState == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func aSettledInstallCannotBeClaimedByTheSDKPath() {
        setInstallState(InstallSignalState(settled: true))

        #expect(!InstallSignalSender.claimForSDK())
    }

    @Test
    func manyConcurrentClaimsHaveOneWinner() async {
        let wins = await withTaskGroup(of: Bool.self) { group in
            for _ in 0..<32 {
                group.addTask { InstallSignalSender.claimForSDK() }
            }
            return await group.reduce(into: 0, { $0 += $1 ? 1 : 0 })
        }

        #expect(wins == 1)
    }

    // The level was raised while a retry waited: the SDK path settles the install, and the waiting
    // retry reads that before it posts.
    @Test
    func aRetryWaitingWhileTheSDKPathClaimsTheInstallMakesNoSecondRequest() async {
        let harness = Harness(
            responses: [.status(500), .status(200)],
            afterSleep: { _ = InstallSignalSender.claimForSDK() }
        )

        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 1)
        #expect(harness.sleeps.value == [.seconds(10)])
        #expect(harness.state == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func theLiveTriggerClaimsThroughTheSameState() {
        let harness = Harness(responses: [])
        let trigger = InstallSignalTrigger.live(harness.sender)

        #expect(trigger.claimForSDK())
        #expect(!trigger.claimForSDK())
        #expect(harness.state == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func twoConcurrentSendsMakeOneRequest() async {
        let harness = Harness(responses: [.status(200), .status(200)], yieldsInTransport: true)

        let sender = harness.sender
        async let first: Void = sender.ensureSent()
        async let second: Void = sender.ensureSent()
        _ = await (first, second)

        #expect(harness.transport.requests.value.count == 1)
        #expect(harness.state.settled)
    }

    // MARK: Retries

    @Test
    func aServerErrorIsRetriedOnceAfterTenSecondsWithTheSameUser() async throws {
        let harness = Harness(responses: [.status(500), .status(200)])

        await harness.sender.ensureSent()

        let requests = harness.transport.requests.value
        #expect(requests.count == 2)
        #expect(harness.sleeps.value == [.seconds(10)])
        let users = try requests.map({ try Self.onlyObject(in: $0)["clientUser"] as? String })
        #expect(users.first == users.last)
        #expect(harness.state == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test
    func transportErrorsBackOffThenWaitForTheNextApplyWithTheSameUser() async throws {
        let harness = Harness(responses: [.failure, .failure, .failure, .failure, .status(200)])

        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 4)
        #expect(harness.sleeps.value == [.seconds(10), .seconds(20), .seconds(40)])
        #expect(!harness.state.settled)
        let kept = try #require(harness.state.clientUser)

        // The next apply (here, a relaunch) sends once more, as the same user, and settles.
        let relaunched = harness.relaunched()
        await relaunched.sender.ensureSent()

        let request = try #require(relaunched.transport.requests.value.first)
        #expect(relaunched.transport.requests.value.count == 1)
        #expect(try Self.onlyObject(in: request)["clientUser"] as? String == kept)
        #expect(relaunched.state == InstallSignalState(settled: true, clientUser: nil))
    }

    // The SDK's drop list: the server rejected the signal and a retry cannot help.
    @Test(arguments: [400, 401, 403, 404, 413, 422, 501, 505])
    func aRejectedSignalSettlesWithoutARetry(status: Int) async {
        let harness = Harness(responses: [.status(status), .status(200)])

        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 1)
        #expect(harness.sleeps.value.isEmpty)
        #expect(harness.state == InstallSignalState(settled: true, clientUser: nil))
    }

    @Test(arguments: [200, 201, 202, 204, 299])
    func everySuccessStatusSettles(status: Int) async {
        let harness = Harness(responses: [.status(status)])

        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 1)
        #expect(harness.state.settled)
    }

    @Test(arguments: [429, 500, 502, 503, 300, 408])
    func otherStatusesAreRetried(status: Int) async {
        let harness = Harness(responses: [.status(status), .status(200)])

        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.count == 2)
        #expect(harness.state.settled)
    }

    // MARK: No credentials

    @Test
    func aNilAppIDNeverCallsTheTransport() async {
        let harness = Harness(responses: [.status(200)], appID: nil)

        await harness.sender.ensureSent()
        await harness.sender.ensureSent()

        #expect(harness.transport.requests.value.isEmpty)
        #expect(harness.state == InstallSignalState())
    }

    // MARK: Persisted state

    @Test
    func theStateDefaultsToNotSettled() {
        #expect(InstallSignalState() == InstallSignalState(settled: false, clientUser: nil))
    }

    @Test(arguments: [
        StoredState(json: "{}", expected: InstallSignalState()),
        StoredState(json: #"{"settled":true}"#, expected: InstallSignalState(settled: true)),
        StoredState(
            json: #"{"settled":"yes","clientUser":"abc"}"#,
            expected: InstallSignalState(clientUser: "abc")
        ),
        StoredState(json: #"{"settled":true,"clientUser":7}"#, expected: InstallSignalState(settled: true)),
        StoredState(
            json: #"{"settled":false,"clientUser":"abc","extra":1}"#,
            expected: InstallSignalState(clientUser: "abc")
        )
    ])
    func theStateDecodesTolerantly(stored: StoredState) throws {
        let decoded = try JSONDecoder().decode(InstallSignalState.self, from: Data(stored.json.utf8))

        #expect(decoded == stored.expected)
    }

    @Test
    func theStateRoundTrips() throws {
        let state = InstallSignalState(settled: false, clientUser: "abc")
        let decoded = try JSONDecoder().decode(InstallSignalState.self, from: JSONEncoder().encode(state))

        #expect(decoded == state)
    }
}

// MARK: Helpers
extension InstallSignalSenderTests {
    private static func onlyObject(in request: URLRequest) throws -> [String: Any] {
        let body = try #require(request.httpBody)
        let array = try #require(try JSONSerialization.jsonObject(with: body) as? [[String: Any]])
        #expect(array.count == 1)
        return try #require(array.first)
    }

    private var installState: InstallSignalState {
        @Shared(.installSignal) var state
        return state
    }

    private func setInstallState(_ value: InstallSignalState) {
        @Shared(.installSignal) var state
        $state.withLock({ $0 = value })
    }

    private static func sha256Hex(_ string: String) -> String {
        SHA256.hash(data: Data(string.utf8))
            .map({ String(format: "%02x", $0) })
            .joined()
    }
}

struct StoredState: Sendable {
    let json: String
    let expected: InstallSignalState
}

/// A canned transport answer.
enum CannedResponse: Sendable {
    case status(Int)
    case failure
}

/// Records every request and answers from a script; past the script's end it answers 200.
final class RecordingTransport: Sendable {
    let requests = LockIsolated<[URLRequest]>([])
    private let responses: LockIsolated<[CannedResponse]>
    private let yields: Bool

    init(responses: [CannedResponse], yields: Bool = false) {
        self.responses = LockIsolated(responses)
        self.yields = yields
    }

    func send(_ request: URLRequest) async throws -> (data: Data, response: URLResponse) {
        requests.withValue({ $0.append(request) })
        if yields {
            for _ in 0..<10 {
                await Task.yield()
            }
        }
        let next = responses.withValue { responses -> CannedResponse in
            responses.isEmpty ? .status(200) : responses.removeFirst()
        }
        switch next {
        case .status(let code):
            let url = request.url ?? URL(fileURLWithPath: "/")
            let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)
            return (data: Data(), response: response ?? URLResponse())

        case .failure:
            throw URLError(.notConnectedToInternet)
        }
    }
}

/// One sender over the case's suite, with a fixed clock, numbered UUIDs and a sleep that
/// records its duration and returns at once.
struct Harness {
    let transport: RecordingTransport
    let sleeps = LockIsolated<[Duration]>([])
    let systemVersionReads = LockIsolated(0)
    let sender: InstallSignalSender

    /// What the sender is given as the running system's version: `iOS 27.2`, as the SDK renders it.
    static let fixedSystemVersion = SystemVersionParameters.parameters(
        platform: "iOS",
        version: OperatingSystemVersion(majorVersion: 27, minorVersion: 2, patchVersion: 1)
    )

    static func uuid(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index)) ?? UUID()
    }

    init(
        responses: [CannedResponse],
        channel: DistributionChannel = .source,
        appID: String? = "TEST-APP-ID",
        yieldsInTransport: Bool = false,
        systemVersion: [String: String] = Self.fixedSystemVersion,
        afterSleep: @escaping @Sendable () -> Void = {}
    ) {
        let transport = RecordingTransport(responses: responses, yields: yieldsInTransport)
        self.transport = transport
        let counter = LockIsolated(0)
        let sleeps = self.sleeps
        let systemVersionReads = self.systemVersionReads
        sender = InstallSignalSender(
            appID: appID,
            salt: "test-salt",
            transport: { try await transport.send($0) },
            now: { Date(timeIntervalSince1970: 1_767_323_045) },
            uuid: {
                counter.withValue { value in
                    defer { value += 1 }
                    return Self.uuid(value)
                }
            },
            sleep: { duration in
                sleeps.withValue({ $0.append(duration) })
                afterSleep()
            },
            distributionChannel: { channel },
            systemVersion: {
                systemVersionReads.withValue({ $0 += 1 })
                return systemVersion
            }
        )
    }

    /// A new sender over the same storage, as after a relaunch.
    func relaunched(responses: [CannedResponse] = []) -> Self {
        Self(responses: responses)
    }

    var state: InstallSignalState {
        @Shared(.installSignal) var state
        return state
    }
}
