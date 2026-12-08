import AppModels
public import Foundation
import OSLogExt

private let logger = Logger(category: .init(describing: DFRequest.self))

public struct DFRequest {
    public var request: URLRequest
    private let stream: InputStream
    private(set) weak var delegate: any DFRequestDelegate?
    private lazy var streamHandler: DFStreamEventHandler?
        = DFStreamEventHandler(request: self)

    public init?(
        _ req: URLRequest,
        delegate: any DFRequestDelegate? = nil
    ) {
        self.delegate = delegate
        request = req.domainIPReplaced()

        if let url = req.url,
           let cookies = HTTPCookieStorage
            .shared.cookies(for: url) {
            // Merged into the headers the request already has, so Host (the original domain that
            // the stream's trust check is bound to), User-Agent and Content-Type survive. The
            // stored cookies win for Cookie.
            for (field, value) in HTTPCookie.requestHeaderFields(with: cookies) {
                request.setValue(value, forHTTPHeaderField: field)
            }
        }

        switch InputStream.create(from: request) {
        case .success(let stream):
            self.stream = stream
        case .failure(let error):
            delegate?.dfRequest(
                request, didFailWithError: error
            )
            return nil
        }

        if request.isHTTPS, let host = request.domain {
            stream.invalidatesCertChain(for: host)
        }
    }

    public mutating func resume() {
        if !request.urlContainsImageURL {
            let urlString = request.url?.absoluteString ?? ""
            logger.debug("Request from: \(urlString)")
        }

        stream.schedule(in: RunLoop.current, forMode: .common)
        stream.delegate = streamHandler
        stream.open()
    }

    public mutating func stop() {
        stream.delegate = nil
        streamHandler = nil
        stream.close()
        delegate = nil
    }
}

// MARK: DFRequestDelegate
public protocol DFRequestDelegate: AnyObject {
    func dfRequestDidFinishLoading(_ request: DFRequest)
    func dfRequest(_ request: DFRequest, didLoad data: Data)
    func dfRequest(_ request: URLRequest, didFailWithError error: any Error)
    func dfRequest(
        _ request: DFRequest, wasRedirectedTo urlRequest: URLRequest,
        redirectResponse: URLResponse
    )
    func dfRequest(
        _ request: DFRequest, didReceive response: URLResponse,
        cacheStoragePolicy policy: URLCache.StoragePolicy
    )
}
