public import AppModels
public import Foundation

/// Zero-dependency RFC 2046 `multipart/form-data` builder with deterministic CRLF formatting.
public struct MultipartFormData: Sendable {
    public let boundary: String
    private var body = Data()

    public init(boundary: String = "Boundary-\(UUID().uuidString)") {
        self.boundary = Self.sanitizeHeaderValue(boundary)
    }

    public var contentTypeHeader: String {
        "multipart/form-data; boundary=\(boundary)"
    }

    public mutating func appendField(name: String, value: String) {
        let safeName = Self.sanitizeQuotedValue(name)
        appendUTF8("--\(boundary)\r\n")
        appendUTF8("Content-Disposition: form-data; name=\"\(safeName)\"\r\n")
        appendUTF8("\r\n")
        appendUTF8(value)
        appendUTF8("\r\n")
    }

    public mutating func appendFile(
        name: String,
        filename: String,
        mimeType: String,
        data: Data
    ) {
        let safeName = Self.sanitizeQuotedValue(name)
        let safeFilename = Self.sanitizeQuotedValue(filename)
        let safeMimeType = Self.sanitizeHeaderValue(mimeType)
        appendUTF8("--\(boundary)\r\n")
        appendUTF8("Content-Disposition: form-data; name=\"\(safeName)\"; filename=\"\(safeFilename)\"\r\n")
        appendUTF8("Content-Type: \(safeMimeType)\r\n")
        appendUTF8("\r\n")
        body.append(data)
        appendUTF8("\r\n")
    }

    public func finalize() -> Data {
        var result = body
        result.append(Data("--\(boundary)--\r\n".utf8))
        return result
    }

    /// Builds the exact File Search (`image_lookup.php`) multipart form body.
    public static func imageSearch(
        payload: ImageSearchUploadPayload,
        options: ImageSearchOptions,
        boundary: String = "Boundary-\(UUID().uuidString)"
    ) -> Self {
        var form = Self(boundary: boundary)
        form.appendFile(
            name: "sfile",
            filename: payload.filename,
            mimeType: payload.mimeType,
            data: payload.data
        )
        form.appendField(name: "f_sfile", value: "File Search")
        if options.useSimilarityScan {
            form.appendField(name: "fs_similar", value: "on")
        }
        if options.onlySearchCovers {
            form.appendField(name: "fs_covers", value: "on")
        }
        return form
    }

    private mutating func appendUTF8(_ string: String) {
        body.append(Data(string.utf8))
    }

    private static func sanitizeHeaderValue(_ value: String) -> String {
        String(value.unicodeScalars.filter { scalar in
            scalar != "\r" && scalar != "\n"
        })
    }

    private static func sanitizeQuotedValue(_ value: String) -> String {
        String(sanitizeHeaderValue(value).unicodeScalars.filter { scalar in
            scalar != "\"" && scalar != "\\"
        })
    }
}
