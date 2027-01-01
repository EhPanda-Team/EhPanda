import AppModels
import Foundation
@testable import NetworkingFeature
import Testing

@Suite
struct MultipartFormDataTests {
    @Test
    func imageSearchDefaultOptionsIncludeSimilarityScanAndExcludeCoversAndExp() throws {
        let payload = ImageSearchUploadPayload(
            data: Data([0xFF, 0xD8, 0xFF, 0xD9]),
            filename: "image.jpg",
            mimeType: "image/jpeg"
        )
        let form = MultipartFormData.imageSearch(
            payload: payload,
            options: ImageSearchOptions(useSimilarityScan: true, onlySearchCovers: false),
            boundary: "TestBoundary123"
        )
        let body = form.finalize()
        let rendered = try #require(String(data: body, encoding: .isoLatin1))

        #expect(form.contentTypeHeader == "multipart/form-data; boundary=TestBoundary123")
        let expected =
            "--TestBoundary123\r\n"
            + "Content-Disposition: form-data; name=\"sfile\"; filename=\"image.jpg\"\r\n"
            + "Content-Type: image/jpeg\r\n"
            + "\r\n"
            + "\u{FF}\u{D8}\u{FF}\u{D9}\r\n"
            + "--TestBoundary123\r\n"
            + "Content-Disposition: form-data; name=\"f_sfile\"\r\n"
            + "\r\n"
            + "File Search\r\n"
            + "--TestBoundary123\r\n"
            + "Content-Disposition: form-data; name=\"fs_similar\"\r\n"
            + "\r\n"
            + "on\r\n"
            + "--TestBoundary123--\r\n"

        #expect(rendered == expected)
        #expect(!rendered.contains("fs_covers"))
        #expect(!rendered.contains("fs_exp"))
    }

    @Test
    func imageSearchExactCoversOnlyOmitsSimilarityAndEmitsCovers() throws {
        let payload = ImageSearchUploadPayload(
            data: Data("pngbytes".utf8),
            filename: "image.png",
            mimeType: "image/png"
        )
        let form = MultipartFormData.imageSearch(
            payload: payload,
            options: ImageSearchOptions(useSimilarityScan: false, onlySearchCovers: true),
            boundary: "ExactBoundary"
        )
        let rendered = try #require(String(data: form.finalize(), encoding: .utf8))

        #expect(rendered.contains("filename=\"image.png\"\r\nContent-Type: image/png\r\n\r\npngbytes\r\n"))
        #expect(rendered.contains("name=\"f_sfile\"\r\n\r\nFile Search\r\n"))
        #expect(rendered.contains("name=\"fs_covers\"\r\n\r\non\r\n"))
        #expect(!rendered.contains("fs_similar"))
        #expect(!rendered.contains("fs_exp"))
        #expect(rendered.hasSuffix("--ExactBoundary--\r\n"))
    }

    @Test
    func sanitizesHeaderInjectionCharactersInBoundaryAndDispositionValues() throws {
        var form = MultipartFormData(boundary: "Safe\r\nInjected")
        form.appendFile(
            name: "sfile\"\r\nX-Evil: 1",
            filename: "photo\"\n.jpg",
            mimeType: "image/jpeg\r\nX-Bad: 2",
            data: Data([0x01])
        )
        form.appendField(name: "field\"\\\r\n", value: "value")
        let rendered = try #require(String(data: form.finalize(), encoding: .utf8))

        #expect(form.boundary == "SafeInjected")
        #expect(rendered.contains("name=\"sfileX-Evil: 1\"; filename=\"photo.jpg\""))
        #expect(rendered.contains("Content-Type: image/jpegX-Bad: 2\r\n"))
        #expect(rendered.contains("name=\"field\"\r\n"))
        #expect(!rendered.contains("\r\nX-Evil:"))
        #expect(!rendered.contains("\r\nX-Bad:"))
    }
}
