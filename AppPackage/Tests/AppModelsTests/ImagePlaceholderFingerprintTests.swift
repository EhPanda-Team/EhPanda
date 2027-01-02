@testable import AppModels
import Foundation
import Testing
import TestingSupport

struct ImagePlaceholderFingerprintTests {
    @Test(arguments: [
        "https://exhentai.org/img/509.gif",
        "https://ehgt.org/g/509.gif",
        "https://exhentai.org/img/509s.gif",
        "https://ehgt.org/g/509s.gif",
        "HTTPS://EXHENTAI.ORG/IMG/509S.GIF?token=abc#section",
        "https://EHGT.ORG/G/509.GIF?retry=1",
        "https://cdn.ehgt.org/g/509s.gif"
    ])
    func matchesKnownLimitPlaceholderURLs(rawURL: String) throws {
        let url = try #require(URL(string: rawURL))
        #expect(ImagePlaceholderFingerprint.isImageLimitReachedURL(url))
        #expect(ImagePlaceholderFingerprint.isImageLimitReachedURLString(rawURL))
    }

    @Test(arguments: [
        "https://ehgt.org/g/my509.gif",
        "https://ehgt.org/g/5090.gif",
        "https://ehgt.org/g/509s.png",
        "https://example.org/g/509s.gif",
        "https://myehgt.org/g/509.gif",
        "https://ehgt.org/g/509s.gif/extra",
        "https://ehgt.org/h/abc/image.jpg",
        ""
    ])
    func rejectsNonLimitLookalikeURLs(rawURL: String) {
        if let url = URL(string: rawURL) {
            #expect(!ImagePlaceholderFingerprint.isImageLimitReachedURL(url))
        }
        #expect(!ImagePlaceholderFingerprint.isImageLimitReachedURLString(rawURL))
    }

    @Test
    func matchesBareSuffixStringsWithLeadingSlashOrExactMatch() {
        #expect(ImagePlaceholderFingerprint.isImageLimitReachedURLString("ehgt.org/g/509s.gif?x=1"))
        #expect(ImagePlaceholderFingerprint.isImageLimitReachedURLString("//exhentai.org/img/509s.gif#frag"))
        #expect(!ImagePlaceholderFingerprint.isImageLimitReachedURLString("notehgt.org/g/509s.gif"))
    }

    @Test
    func validatesCandidateAndImageLimitByteCounts() {
        #expect(ImagePlaceholderFingerprint.imageLimitReachedSmallByteCount == 1_009)
        #expect(
            ImagePlaceholderFingerprint.imageLimitReachedSmallSHA1
                == "6a0379fb64e30cc810f1ef368f586d714beddb04"
        )
        #expect(ImagePlaceholderFingerprint.matchesCandidateByteCount(144_844))
        #expect(ImagePlaceholderFingerprint.matchesCandidateByteCount(28_658))
        #expect(ImagePlaceholderFingerprint.matchesCandidateByteCount(1_009))
        #expect(!ImagePlaceholderFingerprint.matchesCandidateByteCount(1_008))
        #expect(!ImagePlaceholderFingerprint.matchesCandidateByteCount(28_659))

        #expect(ImagePlaceholderFingerprint.matchesImageLimitByteCount(28_658))
        #expect(ImagePlaceholderFingerprint.matchesImageLimitByteCount(1_009))
        #expect(!ImagePlaceholderFingerprint.matchesImageLimitByteCount(144_844))
    }

    @Test
    func matchesExactPlaceholderBytesAndRejectsMismatches() throws {
        let large509URL = try #require(
            TestFixtures.url(forResource: "BandwidthExceeded", withExtension: "html")
        )
        let large509Data = try Data(contentsOf: large509URL)
        #expect(ImagePlaceholderFingerprint.match(large509Data) == .imageLimitReached)

        var mutatedLarge = large509Data
        mutatedLarge[0] = 0
        #expect(ImagePlaceholderFingerprint.match(mutatedLarge) == nil)

        let kokomadeURL = try #require(
            TestFixtures.url(forResource: "Kokomade", withExtension: "jpg")
        )
        let kokomadeData = try Data(contentsOf: kokomadeURL)
        #expect(ImagePlaceholderFingerprint.match(kokomadeData) == .loginRequired)

        let arbitrarySmallData = Data(
            repeating: 0x41,
            count: ImagePlaceholderFingerprint.imageLimitReachedSmallByteCount
        )
        #expect(ImagePlaceholderFingerprint.match(arbitrarySmallData) == nil)

        let smallSHA1 = ImagePlaceholderFingerprint.sha1Hex(for: arbitrarySmallData)
        let matched = ImagePlaceholderFingerprint.$testingEntries.withValue([
            .init(
                byteCount: ImagePlaceholderFingerprint.imageLimitReachedSmallByteCount,
                sha1: smallSHA1,
                fingerprint: .imageLimitReached
            )
        ]) {
            ImagePlaceholderFingerprint.match(arbitrarySmallData)
        }
        #expect(matched == .imageLimitReached)
    }
}
