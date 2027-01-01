public import AppModels
public import Foundation
import NetworkingFeature

/// Session-scoped in-memory cache for per-host File Search (`image_lookup.php`) endpoints.
///
/// Uses static per-host defaults first (`D-06`) and falls back to `var ulhost` discovery on
/// transport failure without persisting any host override to disk.
public actor ImageSearchUploadHostResolver {
    public typealias HostDiscoverer = @Sendable (_ host: GalleryHost) async throws(AppError) -> URL?

    private var cachedEndpoints = [GalleryHost: URL]()
    private let discoverUploadHost: HostDiscoverer

    public init(
        discoverUploadHost: @escaping HostDiscoverer = { host async throws(AppError) in
            try await UploadHostDiscoveryRequest(host: host).response()
        }
    ) {
        self.discoverUploadHost = discoverUploadHost
    }

    public func endpointURL(for host: GalleryHost) -> URL {
        cachedEndpoints[host] ?? host.defaultImageLookupURL
    }

    public func refreshEndpointURL(for host: GalleryHost) async -> URL? {
        let currentURL = endpointURL(for: host)
        let discoveredURL: URL?
        do {
            discoveredURL = try await discoverUploadHost(host)
        } catch {
            return nil
        }
        guard let discoveredURL, discoveredURL != currentURL else {
            return nil
        }
        cachedEndpoints[host] = discoveredURL
        return discoveredURL
    }
}
