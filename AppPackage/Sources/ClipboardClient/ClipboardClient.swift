public import AppTools
public import ComposableArchitecture
public import Foundation

public struct ClipboardClient: Sendable {
    public init(
        url: @escaping @Sendable () -> URL?,
        changeCount: @escaping @Sendable () -> Int,
        saveText: @escaping @Sendable (String) -> Void,
        saveImage: @escaping @Sendable (PlatformImage, Bool) -> Void,
        saveImageData: @escaping @Sendable (Data) -> Bool
    ) {
        self.url = url
        self.changeCount = changeCount
        self.saveText = saveText
        self.saveImage = saveImage
        self.saveImageData = saveImageData
    }

    public let url: @Sendable () -> URL?
    public let changeCount: @Sendable () -> Int
    public let saveText: @Sendable (String) -> Void
    public let saveImage: @Sendable (PlatformImage, Bool) -> Void
    public let saveImageData: @Sendable (Data) -> Bool
}

// MARK: API
public enum ClipboardClientKey: DependencyKey {
    public static let liveValue = ClipboardClient.live
    public static let previewValue = ClipboardClient.noop
    public static let testValue = ClipboardClient.unimplemented
}

extension DependencyValues {
    public var clipboardClient: ClipboardClient {
        get { self[ClipboardClientKey.self] }
        set { self[ClipboardClientKey.self] = newValue }
    }
}

// MARK: Test
extension ClipboardClient {
    public static let noop: Self = .init(
        url: { nil },
        changeCount: { 0 },
        saveText: { _ in },
        saveImage: { _, _ in },
        saveImageData: { _ in false }
    )

    public static func placeholder<Result>() -> Result { fatalError() }

    public static let unimplemented: Self = .init(
        url: IssueReporting.unimplemented(placeholder: placeholder()),
        changeCount: IssueReporting.unimplemented(placeholder: placeholder()),
        saveText: IssueReporting.unimplemented(placeholder: placeholder()),
        saveImage: IssueReporting.unimplemented(placeholder: placeholder()),
        saveImageData: IssueReporting.unimplemented(placeholder: placeholder())
    )
}
