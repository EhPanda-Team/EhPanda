import Darwin
import Foundation
import MachO

nonisolated extension AirCrashReports {
    struct LoadedImage {
        var header: UInt
        var textSize: UInt
        var path: String
    }

    struct LoadedImages {
        private(set) var byUUID: [UUID: LoadedImage] = [:]
        private var appUUIDs = Set<UUID>()
        private var appNames = Set<String>()

        init() {
            let root = Self.appRoot()
            let count = min(_dyld_image_count(), 100_000)
            for index in 0 ..< count {
                guard let header = _dyld_get_image_header(index), let name = _dyld_get_image_name(index),
                      let (uuid, textSize) = Self.identity(of: header)
                else { continue }
                let path = String(cString: name)
                byUUID[uuid] = LoadedImage(header: UInt(bitPattern: header), textSize: textSize, path: path)
                if Self.normalized(path).hasPrefix(root + "/") {
                    appUUIDs.insert(uuid)
                    appNames.insert((path as NSString).lastPathComponent)
                }
            }
            appNames.formUnion(Self.binaryNames(inBundleAt: root))
        }

        func isInApp(image name: String, uuid: UUID) -> Bool {
            if appUUIDs.contains(uuid) { return true }
            if byUUID[uuid] != nil { return false }
            return appNames.contains(name)
        }

        private static func appRoot() -> String {
            let path = normalized(Bundle.main.bundleURL.resolvingSymlinksInPath().path)
            let components = path.split(separator: "/", omittingEmptySubsequences: true)
            guard let app = components.firstIndex(where: { $0.hasSuffix(".app") }) else { return path }
            return "/" + components[...app].joined(separator: "/")
        }

        private static func normalized(_ path: String) -> String {
            path.hasPrefix("/private/") ? String(path.dropFirst(8)) : path
        }

        private static func binaryNames(inBundleAt root: String) -> Set<String> {
            var names = Set<String>()
            let bundle = Bundle(path: root)
            for executable in [Bundle.main.executableURL, bundle?.executableURL] {
                if let name = executable?.lastPathComponent { names.insert(name) }
            }
            var folders = [bundle?.privateFrameworksPath, bundle?.builtInPlugInsPath].compactMap({ $0 })
            #if os(macOS)
            folders += [root + "/Contents/MacOS", root + "/Contents/XPCServices"]
            #endif
            for folder in folders {
                let items: [String]
                do {
                    items = try FileManager.default.contentsOfDirectory(atPath: folder)
                } catch {
                    items = []
                }
                for item in items.prefix(512) {
                    names.insert(item.hasSuffix(".dylib") ? item : (item as NSString).deletingPathExtension)
                }
            }
            return names
        }

        static func identity(of header: UnsafePointer<mach_header>) -> (uuid: UUID, textSize: UInt)? {
            guard header.pointee.magic == MH_MAGIC_64 else { return nil }
            let commandCount = Int(header.pointee.ncmds)
            let commandsSize = Int(header.pointee.sizeofcmds)
            guard commandCount < 65_536, commandsSize < 64 << 20 else { return nil }
            var offset = MemoryLayout<mach_header_64>.size
            let end = offset + commandsSize
            let base = UnsafeRawPointer(header)
            var uuid: UUID?
            var textSize: UInt?
            for _ in 0 ..< commandCount {
                guard offset + 8 <= end else { break }
                let command = base.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
                let size = Int(base.loadUnaligned(fromByteOffset: offset + 4, as: UInt32.self))
                guard size >= 8, offset + size <= end else { break }
                if command == UInt32(LC_UUID), size >= MemoryLayout<uuid_command>.size {
                    var bytes: uuid_t = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
                    withUnsafeMutableBytes(of: &bytes, {
                        $0.copyMemory(from: UnsafeRawBufferPointer(start: base + offset + 8, count: 16))
                    })
                    uuid = UUID(uuid: bytes)
                } else if command == UInt32(LC_SEGMENT_64), size >= MemoryLayout<segment_command_64>.size {
                    let name = UnsafeRawBufferPointer(start: base + offset + 8, count: 16)
                    if name.elementsEqual("__TEXT".utf8 + [UInt8](repeating: 0, count: 10)) {
                        textSize = UInt(base.loadUnaligned(fromByteOffset: offset + 32, as: UInt64.self))
                    }
                }
                offset += size
            }
            guard let uuid, let textSize else { return nil }
            return (uuid, textSize)
        }
    }
}
