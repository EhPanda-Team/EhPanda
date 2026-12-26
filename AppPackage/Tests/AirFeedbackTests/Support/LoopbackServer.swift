import Foundation
import Network
import Synchronization

final class LoopbackServer: Sendable {
    private final class Once: Sendable {
        private let taken = Mutex(false)

        func isFirst() -> Bool {
            taken.withLock { taken in
                defer { taken = true }
                return !taken
            }
        }
    }

    struct Request: Sendable {
        let method: String
        let path: String
        let headers: [String: String]
        let body: Data
    }

    struct Answer: Sendable {
        var status: Int
        var headers: [String: String] = [:]
        var body = Data()
    }

    private let listener: NWListener
    private let queue = DispatchQueue(label: "LoopbackServer")
    private let received = Mutex([Request]())
    private let answer: @Sendable (Request) -> Answer

    let port: UInt16

    init(answer: @escaping @Sendable (Request) -> Answer) async throws {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        let listener = try NWListener(using: parameters)
        self.listener = listener
        self.answer = answer
        let queue = queue
        port = try await withCheckedThrowingContinuation { continuation in
            let once = Once()
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    guard let port = listener.port?.rawValue else { return }
                    if once.isFirst() { continuation.resume(returning: port) }
                case .failed(let error):
                    if once.isFirst() { continuation.resume(throwing: error) }
                default:
                    break
                }
            }
            listener.newConnectionHandler = { _ in }
            listener.start(queue: queue)
        }
        listener.newConnectionHandler = { [self] connection in
            serve(connection)
        }
    }

    func url(_ path: String) -> String {
        "http://localhost:\(port)\(path)"
    }

    var requests: [Request] {
        received.withLock({ $0 })
    }

    func stop() {
        listener.cancel()
    }

    private func serve(_ connection: NWConnection) {
        connection.start(queue: queue)
        read(connection, buffer: Data())
    }

    private func read(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [self] data, _, isComplete, error in
            var buffer = buffer
            if let data { buffer.append(data) }
            if let request = Self.parse(buffer) {
                received.withLock({ $0.append(request) })
                respond(to: connection, with: answer(request))
            } else if isComplete || error != nil {
                connection.cancel()
            } else {
                read(connection, buffer: buffer)
            }
        }
    }

    private func respond(to connection: NWConnection, with answer: Answer) {
        var head = "HTTP/1.1 \(answer.status) Scripted\r\nConnection: close\r\n"
        head += "Content-Length: \(answer.body.count)\r\n"
        for (name, value) in answer.headers.sorted(by: { $0.key < $1.key }) {
            head += "\(name): \(value)\r\n"
        }
        head += "\r\n"
        connection.send(
            content: Data(head.utf8) + answer.body, completion: .contentProcessed({ _ in connection.cancel() })
        )
    }

    private static func parse(_ buffer: Data) -> Request? {
        let separator = Data("\r\n\r\n".utf8)
        guard let end = buffer.range(of: separator) else { return nil }
        let head = String(bytes: buffer[..<end.lowerBound], encoding: .utf8) ?? ""
        let lines = head.components(separatedBy: "\r\n")
        let start = (lines.first ?? "").split(separator: " ")
        guard let method = start.first, let path = start.dropFirst().first else { return nil }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = line[..<colon].lowercased()
            headers[name] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        let length = headers["content-length"].flatMap({ Int($0) }) ?? 0
        let body = buffer[end.upperBound...]
        guard body.count >= length else { return nil }
        return Request(
            method: String(method), path: String(path), headers: headers, body: Data(body.prefix(length))
        )
    }
}
