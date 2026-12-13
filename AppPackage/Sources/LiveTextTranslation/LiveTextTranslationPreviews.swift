#if DEBUG
import AppModels
import SwiftUI

/// One piece of lettering on a preview page: its lines, where the first starts, the pitch between lines and the tilt.
struct LiveTextPreviewLettering {
    let lines: [String]
    let origin: CGPoint
    let lineHeight: Double
    let degrees: Double
}

/// A comic page drawn for previews: speech balloons with lettering, a caption box and a line over
/// busy art, with the groups Live Text would recognize on it and their translations.
private struct PreviewPage {
    typealias Lettering = LiveTextPreviewLettering

    static let size = CGSize(width: 1000, height: 1400)

    let image: CGImage
    let groups: [LiveTextGroup]
    let translations: [UUID: String]
    let sources: [UUID: String]

    /// The page with `letterings`, each translated by the translation at its position.
    init?(letterings: [Lettering], translations: [String]) {
        guard let image = drawLiveTextPreviewPage(size: Self.size, letterings: letterings) else {
            return nil
        }
        var groups = [LiveTextGroup]()
        var translationsByGroup = [UUID: String]()
        var sources = [UUID: String]()
        for (lettering, translation) in zip(letterings, translations) {
            guard let group = LiveTextGroup(blocks: Self.blocks(of: lettering)) else {
                continue
            }
            groups.append(group)
            translationsByGroup[group.id] = translation
            sources[group.id] = lettering.lines.joined(separator: " ")
        }
        self.image = image
        self.groups = groups
        self.translations = translationsByGroup
        self.sources = sources
    }

    /// Each line's bounds as Vision reports them, normalized with the origin at the top left.
    private static func blocks(of lettering: Lettering) -> [LiveTextBlock] {
        let angle = lettering.degrees * .pi / 180
        func point(_ across: Double, _ down: Double) -> CGPoint {
            CGPoint(
                x: (lettering.origin.x + across * cos(angle) - down * sin(angle)) / size.width,
                y: (lettering.origin.y + across * sin(angle) + down * cos(angle)) / size.height
            )
        }
        return lettering.lines.enumerated().map { number, line in
            let width = liveTextPreviewLineWidth(line, lineHeight: lettering.lineHeight)
            let top = Double(number) * lettering.lineHeight
            return LiveTextBlock(
                text: line,
                bounds: LiveTextBounds(
                    topLeft: point(0, top),
                    topRight: point(width, top),
                    bottomLeft: point(0, top + lettering.lineHeight),
                    bottomRight: point(width, top + lettering.lineHeight)
                )
            )
        }
    }
}

private struct PreviewTranslatedPage: View {
    let page: PreviewPage?
    let language: Locale.Language

    var body: some View {
        if let page {
            let translated = LiveTextTranslatedPage.layOut(
                groups: page.groups,
                sources: page.sources,
                translations: page.translations,
                language: language,
                image: page.image
            )
            Image(decorative: page.image, scale: 1)
                .resizable()
                .scaledToFit()
                .overlay {
                    Canvas { context, size in
                        LiveTextTranslationRenderer.draw(
                            translated,
                            focusedGroupID: nil,
                            focusColor: .accentColor,
                            in: context,
                            size: size
                        )
                    }
                }
        }
    }
}

/// English lettering, each to be given its translation.
private let englishLetterings = [
    PreviewPage.Lettering(
        lines: ["WHERE DO YOU THINK", "YOU'RE GOING?"],
        origin: CGPoint(x: 170, y: 170),
        lineHeight: 48,
        degrees: 0
    ),
    PreviewPage.Lettering(
        lines: ["I TOLD YOU TO", "STAY HERE!"],
        origin: CGPoint(x: 600, y: 540),
        lineHeight: 48,
        degrees: -6
    ),
    PreviewPage.Lettering(
        lines: ["MEANWHILE, AT THE", "OLD STATION..."],
        origin: CGPoint(x: 90, y: 850),
        lineHeight: 48,
        degrees: 0
    ),
    PreviewPage.Lettering(lines: ["WAIT!"], origin: CGPoint(x: 400, y: 1180), lineHeight: 48, degrees: 12)
]

/// The same lettering in Japanese, set across.
private let japaneseLetterings = [
    PreviewPage.Lettering(lines: ["どこに行くと", "思ってるの？"], origin: CGPoint(x: 200, y: 170), lineHeight: 48, degrees: 0),
    PreviewPage.Lettering(
        lines: ["ここにいてって", "言ったでしょ！"],
        origin: CGPoint(x: 600, y: 540),
        lineHeight: 48,
        degrees: -6
    ),
    PreviewPage.Lettering(lines: ["その頃、", "古い駅では…"], origin: CGPoint(x: 90, y: 850), lineHeight: 48, degrees: 0),
    PreviewPage.Lettering(lines: ["待って！"], origin: CGPoint(x: 400, y: 1180), lineHeight: 48, degrees: 12)
]

private func previewPage(_ translations: [String]) -> PreviewPage? {
    PreviewPage(letterings: englishLetterings, translations: translations)
}

#Preview("English to Japanese") {
    PreviewTranslatedPage(
        page: previewPage(["どこに行くと思ってるの？", "ここにいてって言ったでしょ！", "その頃、古い駅では…", "待って！"]),
        language: .init(identifier: "ja")
    )
}

#Preview("English to German") {
    PreviewTranslatedPage(
        page: previewPage([
            "Wohin denkst du, gehst du?",
            "Ich habe dir gesagt, du sollst hierbleiben!",
            "Währenddessen am alten Bahnhof …",
            "Warte!"
        ]),
        language: .init(identifier: "de")
    )
}

#Preview("Japanese to English") {
    PreviewTranslatedPage(
        page: PreviewPage(
            letterings: japaneseLetterings,
            translations: [
                "Where do you think you're going?",
                "I told you to stay here!",
                "Meanwhile, at the old station...",
                "Wait!"
            ]
        ),
        language: .init(identifier: "en")
    )
}

#Preview("English to Traditional Chinese") {
    PreviewTranslatedPage(
        page: previewPage(["你以為你要去哪裡？", "我叫你待在這裡！", "與此同時，在舊車站……", "等等！"]),
        language: .init(identifier: "zh-Hant")
    )
}
#endif
