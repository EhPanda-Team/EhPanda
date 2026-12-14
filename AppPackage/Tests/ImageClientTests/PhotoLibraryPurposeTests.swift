import Foundation
import ImageClient
import Testing

struct PhotoLibraryPurposeTests {
    @Test
    func savingWithoutAPurposeStringReturnsFalseBeforePhotoKit() async throws {
        let rootURL = FileManager.default.temporaryDirectory
            .appending(path: "\(UUID().uuidString).bundle", directoryHint: .isDirectory)
        defer { removeTemporaryItem(at: rootURL) }
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
        let info: [String: Any] = [
            "CFBundleIdentifier": "app.ehpanda.tests.no-photo-purpose",
            "CFBundleName": "NoPhotoPurpose"
        ]
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
            .write(to: rootURL.appending(path: "Info.plist", directoryHint: .notDirectory))
        let bundle = try #require(Bundle(url: rootURL))
        #expect(bundle.object(forInfoDictionaryKey: "NSPhotoLibraryAddUsageDescription") == nil)

        let saved = await ImageClient.saveImageDataToPhotoLibrary(Data([0x89, 0x50, 0x4E, 0x47]), bundle: bundle)

        #expect(saved == false)
    }
}
