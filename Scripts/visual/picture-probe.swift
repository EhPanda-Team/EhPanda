// Reads the text and the pixel statistics of candidate pictures for `snapshot_precheck.py` (19-13 Task 1, D-17).
//
// Input, one JSON object per line on standard input:
// `{"path": "...", "languages": ["ja-JP", "en-US"], "bandHeight": N}` (`bandHeight` is optional).
// Output, one JSON object per line on standard output, in the same order:
// `{"path", "width", "height", "lumaDeviation", "dominantShare", "grayRectangles", "lines"}`, or `{"path", "error"}`.
//
// - `lumaDeviation` is the standard deviation of the luminance (0 to 255) and `dominantShare` the share of the most
//   common colour (5 bits a channel): a blank or near-uniform picture has a tiny deviation or a share near 1.
// - `grayRectangles` are the solid rectangles of the colour of the app's image placeholder (`systemGray5` in light
//   and dark), at least `minimumSide` pixels a side: where an image failed to load, the app draws one with a spinner.
// - `lines` is Vision's text, read at twice the picture's size so the smallest text size is legible, with the
//   first language first (the first recognition language picks the model) and a minimum text height far under
//   Vision's default of 1/32 of the image, which misses body text on the iPad.
// - With `bandHeight` (the device's screen height in picture pixels), a picture taller than that is read in bands no
//   taller than `bandHeight`, so the minimum text height is the same number of picture pixels in every band as in a
//   one-screen picture (it is a fraction of the height of the image Vision reads, so one read of a full-page picture
//   would skip its body text, and a read at twice the size of a very tall one exceeds the GPU texture limit and
//   aborts the process). Consecutive bands overlap by `bandOverlap` pixels; each line is kept once, by the band whose
//   owned part (the bands cut at the middle of each overlap) holds the middle of its box, and its box is mapped back
//   to the whole picture. Two reads of one line place its middle about a pixel apart, so a line on a cut could be
//   refused by both bands: a band also keeps lines within `cutSlack` pixels of its owned part, and a line with the
//   same text and a middle within twice that of one already kept is the same line. A picture no taller than
//   `bandHeight`, and a request without it, take the single read.
//   The pixel statistics and the gray rectangles always cover the whole picture.
//
// Compiled once by the pre-check (`swiftc -O`), then run as several processes at a time.

import CoreGraphics
import Foundation
import ImageIO
import Vision

struct Request: Decodable {
    let path: String
    let languages: [String]
    let bandHeight: Int?
}

/// A solid rectangle of a placeholder colour, in pixels from the picture's top left corner.
struct GrayRectangle: Encodable {
    enum CodingKeys: String, CodingKey {
        case left = "x"
        case top = "y"
        case width, height, color
    }

    let left: Int
    let top: Int
    let width: Int
    let height: Int
    let color: String
}

/// A box in normalized coordinates. It encodes as the four numbers `[originX, originY, width, height]`, the form
/// the report reads.
struct Box: Encodable {
    let originX: Double
    let originY: Double
    let width: Double
    let height: Double

    func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(originX)
        try container.encode(originY)
        try container.encode(width)
        try container.encode(height)
    }
}

struct Line: Encodable {
    let text: String
    let confidence: Float
    let box: Box
}

struct Probe: Encodable {
    let path: String
    let width: Int
    let height: Int
    let lumaDeviation: Double
    let dominantShare: Double
    let grayRectangles: [GrayRectangle]
    let lines: [Line]
}

struct Failure: Encodable {
    let path: String
    let error: String
}

enum ProbeError: Error {
    case unreadable
    case noContext
}

struct PixelColor {
    let red: Int
    let green: Int
    let blue: Int
}

struct PlaceholderColor {
    let name: String
    let color: PixelColor
}

/// The placeholder colour, `UIColor.systemGray5`, as drawn in light and dark.
let placeholderColors = [
    PlaceholderColor(name: "systemGray5-light", color: PixelColor(red: 229, green: 229, blue: 234)),
    PlaceholderColor(name: "systemGray5-dark", color: PixelColor(red: 44, green: 44, blue: 46))
]
let minimumSide = 24
let ocrScale = 2
/// How far consecutive bands overlap, in picture pixels (scale 1). A line is kept whole only when the band that owns
/// its middle also holds all of it, which a line no taller than this always is (the owned part starts half of it
/// inside the band). Of the 27,000 lines read in the 1,044 rehearsal pictures, 99 % are at most 72 pixels tall (the
/// largest AX5 titles); 160 is more than twice that. The few taller boxes are Vision's reading of rows of dots and
/// icons, which no check uses.
let bandOverlap = 160
/// How far past its owned part a band still keeps a line, in picture pixels: more than the pixel or so by which two
/// reads of one line differ, far less than the 80 pixels between a cut and the edge of either band.
let cutSlack = 8.0

func loadImage(at path: String) throws -> CGImage {
    let url = URL(fileURLWithPath: path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { throw ProbeError.unreadable }
    return image
}

/// The image's pixels as sRGB RGBA, 8 bits a channel, rows top first.
func pixels(of image: CGImage) throws -> [UInt8] {
    let width = image.width
    let height = image.height
    var buffer = [UInt8](repeating: 0, count: width * height * 4)
    let drawn = buffer.withUnsafeMutableBytes { bytes -> Bool in
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return false }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
    }
    guard drawn else { throw ProbeError.noContext }
    return buffer
}

/// The colour of the pixel at `pixel`, counted in rows top first, or nil past the buffer's end.
func color(at pixel: Int, in buffer: [UInt8]) -> PixelColor? {
    let redIndex = pixel * 4
    let greenIndex = redIndex + 1
    let blueIndex = greenIndex + 1
    guard buffer.indices.contains(redIndex), buffer.indices.contains(greenIndex), buffer.indices.contains(blueIndex)
    else { return nil }
    return PixelColor(red: Int(buffer[redIndex]), green: Int(buffer[greenIndex]), blue: Int(buffer[blueIndex]))
}

func statistics(of buffer: [UInt8], count: Int) -> (deviation: Double, dominantShare: Double) {
    var sum = 0.0
    var squares = 0.0
    var histogram = [Int: Int]()
    for pixel in 0..<count {
        guard let color = color(at: pixel, in: buffer) else { break }
        let luma = 0.2126 * Double(color.red) + 0.7152 * Double(color.green) + 0.0722 * Double(color.blue)
        sum += luma
        squares += luma * luma
        histogram[(color.red >> 3) << 10 | (color.green >> 3) << 5 | color.blue >> 3, default: 0] += 1
    }
    let mean = sum / Double(count)
    let variance = max(0, squares / Double(count) - mean * mean)
    return (variance.squareRoot(), Double(histogram.values.max() ?? 0) / Double(count))
}

/// Solid rectangles of one colour: rows whose run of that colour, at least `minimumSide` wide, overlaps the run of
/// the row above, stacked at least `minimumSide` high. A spinner splits a row's run; the rows above and below it
/// still hold the rectangle's full width.
func rectangles(in buffer: [UInt8], width: Int, height: Int) -> [GrayRectangle] {
    /// The rectangle being stacked: its top row and the columns its rows share so far.
    struct Stack {
        let top: Int
        let left: Int
        let right: Int
    }

    var found = [GrayRectangle]()
    for placeholder in placeholderColors {
        let target = placeholder.color
        var open: Stack?
        func close(at row: Int) {
            if let current = open, row - current.top >= minimumSide {
                found.append(GrayRectangle(left: current.left, top: current.top, width: current.right - current.left,
                                           height: row - current.top, color: placeholder.name))
            }
            open = nil
        }
        for row in 0..<height {
            var best: (left: Int, right: Int)?
            var start: Int?
            for column in 0...width {
                let matches = column < width && color(at: row * width + column, in: buffer).map({ pixel in
                    abs(pixel.red - target.red) <= 1 && abs(pixel.green - target.green) <= 1
                        && abs(pixel.blue - target.blue) <= 1
                }) == true
                if matches, start == nil {
                    start = column
                } else if !matches, let left = start {
                    if column - left >= minimumSide, column - left > (best.map({ $0.right - $0.left }) ?? 0) {
                        best = (left, column)
                    }
                    start = nil
                }
            }
            if let run = best, let current = open, run.left < current.right, current.left < run.right {
                open = Stack(top: current.top, left: max(current.left, run.left), right: min(current.right, run.right))
            } else {
                close(at: row)
                if let run = best {
                    open = Stack(top: row, left: run.left, right: run.right)
                }
            }
        }
        close(at: height)
    }
    return found
}

func scaled(_ image: CGImage, by factor: Int) throws -> CGImage {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
            data: nil, width: image.width * factor, height: image.height * factor, bitsPerComponent: 8,
            bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          )
    else { throw ProbeError.noContext }
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width * factor, height: image.height * factor))
    guard let result = context.makeImage() else { throw ProbeError.noContext }
    return result
}

func textRequest(languages: [String]) -> RecognizeTextRequest {
    var request = RecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = languages.map(Locale.Language.init(identifier:))
    request.usesLanguageCorrection = true
    request.minimumTextHeightFraction = 0.008
    return request
}

func text(in image: CGImage, languages: [String]) async throws -> [Line] {
    let observations = try await textRequest(languages: languages).perform(on: try scaled(image, by: ocrScale))
    return observations.compactMap { observation in
        guard let candidate = observation.topCandidates(1).first else { return nil }
        let box = observation.boundingBox.cgRect
        return Line(text: candidate.string, confidence: candidate.confidence,
                    box: Box(originX: box.origin.x, originY: box.origin.y, width: box.width, height: box.height))
    }
}

/// One band of a tall picture: the rows it reads, and the rows whose lines it keeps.
struct Band {
    let top: Int
    let bottom: Int
    let ownedTop: Int
    let ownedBottom: Int
}

/// The bands of a picture `height` pixels tall, each at most `bandHeight` tall: the first at the top, then one every
/// `bandHeight - overlap` rows, the last one moved up to end at the picture's end. Each owns the rows between the
/// middles of its two overlaps (the first from the top, the last to the bottom), so the owned parts tile the picture.
func bands(height: Int, bandHeight: Int, overlap: Int) -> [Band] {
    let gap = min(overlap, bandHeight / 4)
    var starts = [Int]()
    var start = 0
    while start + bandHeight < height {
        starts.append(start)
        start += bandHeight - gap
    }
    starts.append(height - bandHeight)
    let ends = starts.map({ $0 + bandHeight })
    // Each band with the end of the one above it and the start of the one below it, if there is one.
    let previousEnds: [Int?] = [nil] + ends.dropLast().map({ Optional($0) })
    let nextStarts: [Int?] = starts.dropFirst().map({ Optional($0) }) + [nil]
    return zip(zip(starts, ends), zip(previousEnds, nextStarts)).map({ band, neighbours in
        let (start, end) = band
        let (previousEnd, nextStart) = neighbours
        return Band(
            top: start, bottom: end,
            ownedTop: previousEnd.map({ (start + $0) / 2 }) ?? 0,
            ownedBottom: nextStart.map({ ($0 + end) / 2 }) ?? height
        )
    })
}

/// The text of a picture read in bands (see `bands`), each line once, with its box in the whole picture's normalized
/// coordinates (origin at the bottom left, as Vision gives them).
func text(in image: CGImage, languages: [String], bandHeight: Int) async throws -> [Line] {
    guard bandHeight > 0, image.height > bandHeight else { return try await text(in: image, languages: languages) }
    var lines = [Line]()
    var middles = [Double]()
    let whole = Double(image.height)
    for band in bands(height: image.height, bandHeight: bandHeight, overlap: bandOverlap) {
        let rows = Double(band.bottom - band.top)
        guard let part = image.cropping(to: CGRect(x: 0, y: band.top, width: image.width,
                                                   height: band.bottom - band.top))
        else { throw ProbeError.noContext }
        for line in try await text(in: part, languages: languages) {
            let below = Double(image.height - band.bottom)
            let middleFromTop = whole - (below + (line.box.originY + line.box.height / 2) * rows)
            guard middleFromTop >= Double(band.ownedTop) - cutSlack,
                  middleFromTop < Double(band.ownedBottom) + cutSlack
            else { continue }
            let kept = zip(lines, middles).contains(where: { seen, middle in
                seen.text == line.text && abs(middle - middleFromTop) <= 2 * cutSlack
            })
            guard !kept else { continue }
            middles.append(middleFromTop)
            lines.append(Line(text: line.text, confidence: line.confidence,
                              box: Box(originX: line.box.originX, originY: (below + line.box.originY * rows) / whole,
                                       width: line.box.width, height: line.box.height * rows / whole)))
        }
    }
    return lines
}

func probe(_ request: Request) async throws -> Probe {
    let image = try loadImage(at: request.path)
    let buffer = try pixels(of: image)
    let stats = statistics(of: buffer, count: image.width * image.height)
    let lines: [Line]
    if let bandHeight = request.bandHeight {
        lines = try await text(in: image, languages: request.languages, bandHeight: bandHeight)
    } else {
        lines = try await text(in: image, languages: request.languages)
    }
    return Probe(
        path: request.path, width: image.width, height: image.height, lumaDeviation: stats.deviation,
        dominantShare: stats.dominantShare,
        grayRectangles: rectangles(in: buffer, width: image.width, height: image.height),
        lines: lines
    )
}

let decoder = JSONDecoder()
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
while let input = readLine() {
    guard !input.isEmpty else { continue }
    let output: Data
    do {
        let request = try decoder.decode(Request.self, from: Data(input.utf8))
        do {
            output = try encoder.encode(try await probe(request))
        } catch {
            output = try encoder.encode(Failure(path: request.path, error: String(describing: error)))
        }
    } catch {
        output = Data(#"{"error":"unreadable request"}"#.utf8)
    }
    FileHandle.standardOutput.write(output + Data("\n".utf8))
}
