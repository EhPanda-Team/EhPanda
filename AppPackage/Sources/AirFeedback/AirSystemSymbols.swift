import Darwin
import Foundation
import MachO
import ObjectiveC

nonisolated extension AirCrashReports {
    enum SystemSymbols {
        static func resolve(
            _ keys: Set<AirSystemSymbolKey>, in loaded: LoadedImages
        ) -> [AirSystemSymbolKey: AirSystemSymbol] {
            var targets: [AirSymbolTarget] = []
            for key in keys {
                guard let image = loaded.byUUID[key.uuid], key.offset < UInt64(image.textSize) else { continue }
                targets.append(AirSymbolTarget(key: key, image: image, address: image.header &+ UInt(key.offset)))
            }
            guard !targets.isEmpty else { return [:] }
            var seen = Set<UInt>()
            let images = targets.map(\.image).filter({ seen.insert($0.header).inserted })
            let methods = ObjCMethods(images: images)
            let demangle = swiftDemangle()
            var symbols: [AirSystemSymbolKey: AirSystemSymbol] = [:]
            for target in targets {
                symbols[target.key] = symbol(at: target.address, in: target.image, methods: methods, demangle: demangle)
            }
            return symbols
        }

        static func symbol(
            at address: UInt, in image: LoadedImage, methods: ObjCMethods, demangle: AirDemangle?
        ) -> AirSystemSymbol? {
            var best: AirSymbolCandidate?
            var info = Dl_info()
            if dladdr(UnsafeRawPointer(bitPattern: address), &info) != 0,
               UInt(bitPattern: info.dli_fbase) == image.header,
               let name = info.dli_sname, let start = info.dli_saddr.map({ strip(UInt(bitPattern: $0)) }),
               start <= address, start >= image.header {
                let text = String(cString: name)
                if text != "<redacted>" { best = AirSymbolCandidate(name: text, start: start, isMangled: true) }
            }
            if let method = methods.closest(atOrBelow: address, in: image), method.start > best?.start ?? 0 {
                best = method
            }
            guard let best else { return nil }
            let name = best.isMangled ? demangled(best.name, with: demangle) : best.name
            return AirSystemSymbol(name: String(name.prefix(1024)), offset: UInt64(address - best.start))
        }

        static func swiftDemangle() -> AirDemangle? {
            dlsym(UnsafeMutableRawPointer(bitPattern: -2), "swift_demangle")
                .map({ unsafeBitCast($0, to: AirDemangle.self) })
        }

        static func demangled(_ name: String, with demangle: AirDemangle?) -> String {
            guard let demangle, ["$s", "_$s", "$S", "_$S", "$e", "_T0"].contains(where: name.hasPrefix) else {
                return name
            }
            return name.withCString { mangled in
                guard let result = demangle(mangled, strlen(mangled), nil, nil, 0) else { return name }
                defer { free(result) }
                return String(cString: result)
            }
        }

        static func strip(_ pointer: UInt) -> UInt {
            pointer & 0x0000_7FFF_FFFF_FFFF
        }
    }

    struct ObjCMethods {
        private var byImage: [UInt: [AirObjCMethod]] = [:]

        init(images: [LoadedImage]) {
            guard let runtime = AirObjCRuntime() else { return }
            let sortedImages = images.sorted(by: { $0.header < $1.header })
            var paths = images.map(\.path)
            if let objc = class_getImageName(NSObject.self).map({ String(cString: $0) }), !paths.contains(objc) {
                paths.append(objc)
            }
            for path in paths {
                var count: UInt32 = 0
                guard let names = objc_copyClassNamesForImage(path, &count) else { continue }
                defer { free(names) }
                for name in UnsafeBufferPointer(start: names, count: Int(min(count, 500_000))) {
                    guard let cls = runtime.lookUp(name) else { continue }
                    var found = Self.methods(of: cls, named: name, isMeta: false, in: runtime)
                    if let meta = runtime.getClass(cls) {
                        found += Self.methods(of: meta, named: name, isMeta: true, in: runtime)
                    }
                    for method in found {
                        guard let image = sortedImages.last(atOrBelow: method.start, by: \.header),
                              method.start < image.header &+ image.textSize
                        else { continue }
                        byImage[image.header, default: []].append(method)
                    }
                }
            }
            for header in byImage.keys {
                byImage[header]?.sort(by: { $0.start < $1.start })
            }
        }

        private static func methods(
            of cls: UnsafeRawPointer, named className: UnsafePointer<CChar>, isMeta: Bool, in runtime: AirObjCRuntime
        ) -> [AirObjCMethod] {
            var count: UInt32 = 0
            guard let list = runtime.copyMethods(cls, &count) else { return [] }
            defer { free(list) }
            return UnsafeBufferPointer(start: list, count: Int(min(count, 100_000))).map({ method in
                let implementation = UInt(bitPattern: Int(bitPattern: method_getImplementation(method)))
                return AirObjCMethod(
                    start: SystemSymbols.strip(implementation),
                    className: className,
                    selector: method_getName(method),
                    isMeta: isMeta
                )
            })
        }

        func closest(atOrBelow address: UInt, in image: LoadedImage) -> AirSymbolCandidate? {
            guard let method = byImage[image.header]?.last(atOrBelow: address, by: \.start) else { return nil }
            let kind = method.isMeta ? "+" : "-"
            let name = "\(kind)[\(String(cString: method.className)) \(String(cString: sel_getName(method.selector)))]"
            return AirSymbolCandidate(name: name, start: method.start, isMangled: false)
        }
    }
}

nonisolated private extension Array {
    func last(atOrBelow address: UInt, by start: KeyPath<Element, UInt>) -> Element? {
        var low = startIndex
        var high = endIndex
        while low < high {
            let middle = (low + high) / 2
            if self[middle][keyPath: start] <= address { low = middle + 1 } else { high = middle }
        }
        return prefix(low).last
    }
}

nonisolated struct AirSystemSymbolKey: Hashable {
    var uuid: UUID
    var offset: UInt64
}

nonisolated struct AirSystemSymbol: Equatable {
    var name: String
    var offset: UInt64
}

nonisolated struct AirSymbolTarget {
    var key: AirSystemSymbolKey
    var image: AirCrashReports.LoadedImage
    var address: UInt
}

nonisolated struct AirSymbolCandidate {
    var name: String
    var start: UInt
    var isMangled: Bool
}

typealias AirDemangle = @convention(c) (
    UnsafePointer<CChar>?, Int, UnsafeMutablePointer<CChar>?, UnsafeMutablePointer<Int>?, UInt32
) -> UnsafeMutablePointer<CChar>?

nonisolated struct AirObjCMethod {
    var start: UInt
    var className: UnsafePointer<CChar>
    var selector: Selector
    var isMeta: Bool
}

nonisolated private struct AirObjCRuntime {
    typealias LookUp = @convention(c) (UnsafePointer<CChar>) -> UnsafeRawPointer?
    typealias GetClass = @convention(c) (UnsafeRawPointer) -> UnsafeRawPointer?
    typealias CopyMethods = @convention(c) (
        UnsafeRawPointer, UnsafeMutablePointer<UInt32>
    ) -> UnsafeMutablePointer<OpaquePointer>?

    let lookUp: LookUp
    let getClass: GetClass
    let copyMethods: CopyMethods

    init?() {
        func function<T>(_ name: String, _ type: T.Type) -> T? {
            dlsym(UnsafeMutableRawPointer(bitPattern: -2), name).map({ unsafeBitCast($0, to: type) })
        }
        guard let lookUp = function("objc_lookUpClass", LookUp.self),
              let getClass = function("object_getClass", GetClass.self),
              let copyMethods = function("class_copyMethodList", CopyMethods.self)
        else { return nil }
        self.lookUp = lookUp
        self.getClass = getClass
        self.copyMethods = copyMethods
    }
}
