@testable import AppModels
import ComposableArchitecture
import Foundation
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SiteProfileCopyStateTests {
    @Test
    func persistsPendingCopyUnderDedicatedKeyWithFieldOrderAndEmptyValues() throws {
        @Dependency(\.defaultAppStorage) var defaults
        @Shared(.siteProfileCopy) var copyState
        #expect(copyState == SiteProfileCopyState())

        let fields = [
            SiteProfileFormField(name: "uh", value: "0"),
            SiteProfileFormField(name: "vp", value: ""),
            SiteProfileFormField(name: "xn_0", value: "on"),
            SiteProfileFormField(name: "apply", value: "Apply")
        ]
        let pending = PendingSiteProfileCopy(
            memberID: "123456",
            sourceProfileValue: 1,
            fields: fields
        )

        $copyState.withLock { state in
            state.setPending(pending, for: .ehentai)
        }

        @Shared(.siteProfileCopy) var reopened
        let restored = try #require(reopened.pending(for: .ehentai))
        #expect(restored == pending)
        #expect(restored.memberID == "123456")
        #expect(restored.sourceProfileValue == 1)
        #expect(restored.fields == fields)

        let stored = try #require(defaults.data(forKey: "siteProfileCopy"))
        let object = try #require(JSONSerialization.jsonObject(with: stored) as? [String: Any])
        #expect(object["schemaVersion"] as? Int == 1)
        #expect(object["pendingByHost"] is [String: Any])
    }

    @Test
    func scopesPendingEntriesPerHostAndClearLeavesOtherHostsUntouched() {
        var state = SiteProfileCopyState()
        let ehPending = PendingSiteProfileCopy(
            memberID: "1001",
            sourceProfileValue: 1,
            fields: [SiteProfileFormField(name: "vp", value: "")]
        )
        let exPending = PendingSiteProfileCopy(
            memberID: "1001",
            sourceProfileValue: 2,
            fields: [SiteProfileFormField(name: "uh", value: "1")]
        )

        state.setPending(ehPending, for: .ehentai)
        #expect(state.pending(for: .ehentai) == ehPending)
        #expect(state.pending(for: .exhentai) == nil)

        state.clearPending(for: .exhentai)
        #expect(state.pending(for: .ehentai) == ehPending)

        state.setPending(exPending, for: .exhentai)
        state.clearPending(for: .ehentai)
        #expect(state.pending(for: .ehentai) == nil)
        #expect(state.pending(for: .exhentai) == exPending)
    }

    @Test(arguments: [
        SiteProfileCopyStateTests.storedJSON(schemaVersion: 2, memberID: "123", hasFields: true),
        SiteProfileCopyStateTests.storedJSON(schemaVersion: 0, memberID: "123", hasFields: true),
        SiteProfileCopyStateTests.storedJSON(schemaVersion: 1, memberID: "", hasFields: true),
        SiteProfileCopyStateTests.storedJSON(schemaVersion: 1, memberID: "123", hasFields: false)
    ])
    func decodingRejectsInvalidSchemaVersionEmptyMemberIDOrEmptyFields(json: String) {
        do {
            _ = try JSONDecoder().decode(SiteProfileCopyState.self, from: Data(json.utf8))
            Issue.record("Expected SiteProfileCopyState decoding to fail for invalid payload")
        } catch let error as DecodingError {
            guard case .dataCorrupted = error else {
                Issue.record("Expected DecodingError.dataCorrupted, got \(error)")
                return
            }
        } catch {
            Issue.record("Expected DecodingError.dataCorrupted, got \(error)")
        }
    }

    @Test
    func corruptPersistedBlobFallsBackToEmptyStateInSharedStorage() {
        @Dependency(\.defaultAppStorage) var defaults
        let invalidJSON = Self.storedJSON(schemaVersion: 1, memberID: "", hasFields: true)
        defaults.set(Data(invalidJSON.utf8), forKey: "siteProfileCopy")

        @Shared(.siteProfileCopy) var copyState
        #expect(copyState == SiteProfileCopyState())
    }

    @Test
    func schemaHistoryIsWellFormed() {
        #expect(SiteProfileCopyState.hasWellFormedSchemas)
    }

    @Test
    func resettingSettingLeavesSiteProfileCopyIntact() {
        @Shared(.setting) var setting
        @Shared(.siteProfileCopy) var copyState

        let pending = PendingSiteProfileCopy(
            memberID: "654321",
            sourceProfileValue: 1,
            fields: [SiteProfileFormField(name: "uh", value: "0")]
        )
        $copyState.withLock { state in
            state.setPending(pending, for: .ehentai)
        }
        $setting.withLock { value in
            value.galleryHost = .exhentai
            value.showNewDawnGreeting = true
        }
        $setting.withLock { value in
            value = Setting()
        }

        #expect(setting == Setting())
        #expect(copyState.pending(for: .ehentai) == pending)
    }
}

extension SiteProfileCopyStateTests {
    static func storedJSON(schemaVersion: Int, memberID: String, hasFields: Bool) -> String {
        let fields = hasFields ? #"[{"name":"uh","value":"0"}]"# : "[]"
        let entry = #"{"memberID":"\#(memberID)","sourceProfileValue":1,"fields":\#(fields)}"#
        return #"{"schemaVersion":\#(schemaVersion),"pendingByHost":{"E-Hentai":\#(entry)}}"#
    }
}
