import Foundation

nonisolated struct AirCallStackScanner {
    private enum Container {
        case object
        case array(key: String?)
    }

    private struct OpenObject {
        var order: Int
        var isThread: Bool
        var key: String?
        var name: String?
        var uuid: UUID?
        var offset: UInt64?
        var isAttributed = false
    }

    private struct OrderedFrame {
        var order: Int
        var frame: AirCrashReports.ScannedFrame
    }

    private struct OpenThread {
        var isCrashed = false
        var frames: [OrderedFrame] = []
    }

    private static let delimiters = Set(",:{}[]\" \t\r\n".utf8)

    private var containers: [Container] = []
    private var objects: [OpenObject] = []
    private var threads: [OpenThread] = []
    private var openedCount = 0

    static func threads(in json: Data) -> [AirCrashReports.ScannedThread]? {
        var scanner = Self()
        guard scanner.read([UInt8](json)[...]), scanner.containers.isEmpty else { return nil }
        return scanner.threads.map({ thread in
            AirCrashReports.ScannedThread(
                crashed: thread.isCrashed,
                frames: thread.frames.sorted(by: { $0.order < $1.order }).map(\.frame)
            )
        })
    }

    private mutating func read(_ bytes: ArraySlice<UInt8>) -> Bool {
        var rest = bytes
        while let byte = rest.first {
            switch byte {
            case UInt8(ascii: "{"):
                openObject()
                rest.removeFirst()
            case UInt8(ascii: "}"):
                guard closeObject() else { return false }
                rest.removeFirst()
            case UInt8(ascii: "["):
                containers.append(.array(key: consumeKey()))
                rest.removeFirst()
            case UInt8(ascii: "]"):
                guard case .array = containers.popLast() else { return false }
                rest.removeFirst()
            case UInt8(ascii: "\""):
                rest.removeFirst()
                guard let end = Self.closingQuote(in: rest) else { return false }
                take(rest[..<end])
                rest = rest[end...].dropFirst()
            case UInt8(ascii: ","), UInt8(ascii: ":"), UInt8(ascii: " "), 0x09, 0x0A, 0x0D:
                rest.removeFirst()
            default:
                let literal = rest.prefix(while: { !Self.delimiters.contains($0) })
                take(literal)
                rest = rest[literal.endIndex...]
            }
        }
        return true
    }

    private static func closingQuote(in bytes: ArraySlice<UInt8>) -> Int? {
        var isEscaped = false
        for (candidate, byte) in zip(bytes.indices, bytes) {
            if isEscaped {
                isEscaped = false
            } else if byte == UInt8(ascii: "\\") {
                isEscaped = true
            } else if byte == UInt8(ascii: "\"") {
                return candidate
            }
        }
        return nil
    }

    private mutating func openObject() {
        var isThread = false
        if case let .array(key) = containers.last, key == "callStacks" { isThread = true }
        _ = consumeKey()
        containers.append(.object)
        objects.append(OpenObject(order: openedCount, isThread: isThread))
        openedCount += 1
        if isThread { threads.append(OpenThread()) }
    }

    private mutating func closeObject() -> Bool {
        guard case .object = containers.popLast(), let object = objects.popLast() else { return false }
        guard let current = threads.indices.last else { return true }
        if object.isThread {
            threads[current].isCrashed = object.isAttributed
        } else if let uuid = object.uuid, let offset = object.offset {
            let frame = AirCrashReports.ScannedFrame(image: object.name ?? "", uuid: uuid, offset: offset)
            threads[current].frames.append(OrderedFrame(order: object.order, frame: frame))
        }
        return true
    }

    private mutating func consumeKey() -> String? {
        guard case .object = containers.last, let current = objects.indices.last else { return nil }
        defer { objects[current].key = nil }
        return objects[current].key
    }

    private mutating func take(_ bytes: ArraySlice<UInt8>) {
        guard case .object = containers.last, let current = objects.indices.last else { return }
        let value = String(bytes: bytes, encoding: .utf8) ?? ""
        guard let key = objects[current].key else {
            objects[current].key = value
            return
        }
        switch key {
        case "binaryName": objects[current].name = value
        case "binaryUUID": objects[current].uuid = UUID(uuidString: value)
        case "offsetIntoBinaryTextSegment": objects[current].offset = UInt64(value)
        case "threadAttributed": objects[current].isAttributed = value == "true"
        default: break
        }
        objects[current].key = nil
    }
}
