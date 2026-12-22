import CryptoKit
import DeviceCheck
import Foundation

nonisolated struct AirDeviceProof {
    static let keyIDKey = "AirDeviceProof.keyID"
    static let refusedKey = "AirDeviceProof.refusedBuild"

    let settings: AirCrashReportSettings
    let destination: AirCrashReportDestination

    func headers(for body: Data) async -> [String: String] {
        await Attestation.shared.headers(for: body, proof: self)
    }

    func handle(status: String?) async {
        if status == "unknown-key" {
            await Attestation.shared.forget(settings.defaults())
        }
    }

    func post(to url: URL, body: Data?) async throws -> (data: Data, statusCode: Int) {
        var request = AirRequest.post(to: url, appKey: destination.appKey, userAgent: settings.userAgent)
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = body
        }
        request.timeoutInterval = 30
        let (data, response) = try await settings.session.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private actor Attestation {
        static let shared = Attestation()

        func forget(_ defaults: sending UserDefaults) {
            defaults.removeObject(forKey: AirDeviceProof.keyIDKey)
        }

        func headers(for body: Data, proof: AirDeviceProof) async -> [String: String] {
            let settings = proof.settings
            let service = DCAppAttestService.shared
            guard service.isSupported,
                  let teamID = settings.teamID, teamID.count == 10,
                  let bundleID = Bundle.main.bundleIdentifier
            else { return [:] }
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
            if settings.defaults().string(forKey: AirDeviceProof.refusedKey) == build { return [:] }
            var keyID = settings.defaults().string(forKey: AirDeviceProof.keyIDKey)
            if keyID == nil {
                keyID = await attest(service, appID: "\(teamID).\(bundleID)", build: build, proof: proof)
            }
            guard let keyID else { return [:] }
            do {
                let assertion = try await service.generateAssertion(
                    keyID, clientDataHash: Data(SHA256.hash(data: body))
                )
                return ["X-Attest-Key-Id": keyID, "X-Attest-Assertion": assertion.base64EncodedString()]
            } catch let error as DCError where error.code == .invalidKey {
                forget(settings.defaults())
                return [:]
            } catch {
                return [:]
            }
        }

        private func attest(
            _ service: DCAppAttestService, appID: String, build: String, proof: AirDeviceProof
        ) async -> String? {
            let base = proof.destination.endpoint
                .deletingLastPathComponent()
                .appending(path: "attestation", directoryHint: .notDirectory)
            do {
                let issued = try await proof.post(
                    to: base.appending(path: "challenge", directoryHint: .notDirectory), body: nil
                )
                guard issued.statusCode == 201,
                      let answer = try JSONSerialization.jsonObject(with: issued.data) as? [String: Any],
                      let challenge = answer["challenge"] as? String
                else { return nil }
                let keyID = try await service.generateKey()
                let attestation = try await service.attestKey(
                    keyID, clientDataHash: Data(SHA256.hash(data: Data(challenge.utf8)))
                )
                let body = try JSONSerialization.data(withJSONObject: [
                    "scheme": "app-attest", "keyId": keyID, "attestation": attestation.base64EncodedString(),
                    "challenge": challenge, "appId": appID
                ])
                let verdict = try await proof.post(to: base, body: body)
                switch verdict.statusCode {
                case 201:
                    proof.settings.defaults().set(keyID, forKey: AirDeviceProof.keyIDKey)
                    return keyID
                case 422:
                    proof.settings.defaults().set(build, forKey: AirDeviceProof.refusedKey)
                    return nil
                default:
                    return nil
                }
            } catch {
                return nil
            }
        }
    }
}
