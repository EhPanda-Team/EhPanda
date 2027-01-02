import AppModels
import AppTools
import LiveTextTranslation
import SwiftUI
#if !os(visionOS)
import Translation
#endif

struct LiveTextView: View {
    private let liveTextGroups: [LiveTextGroup]
    private let focusedLiveTextGroup: LiveTextGroup?
    private let tapAction: (LiveTextGroup) -> Void
    @State private var size: CGSize = .zero
    @State private var translation = LiveTextTranslationPresentation()
    #if os(macOS)
    @State private var hoveredGroupID: UUID?
    #endif
    @Environment(LiveTextTranslator.self) private var translator: LiveTextTranslator?
    #if !os(visionOS)
    @Environment(\.layoutDirection) private var uiLayoutDirection
    #endif
    @Environment(\.readerZoom) private var readerZoom

    init(
        liveTextGroups: [LiveTextGroup],
        focusedLiveTextGroup: LiveTextGroup?,
        tapAction: @escaping (LiveTextGroup) -> Void
    ) {
        self.liveTextGroups = liveTextGroups
        self.focusedLiveTextGroup = focusedLiveTextGroup
        self.tapAction = tapAction
    }

    var body: some View {
        let translatedPage = translator?.translatedPage(of: liveTextGroups)
        liveTextContent(translatedPage: translatedPage)
            // Vision bounding coordinates and SwiftUI `.position` hit boxes are physical LTR.
            .environment(\.layoutDirection, .leftToRight)
            // The system's translation of the tapped group. One state decides whether it is showing, so a
            // second tap while it is cannot present it again.
            #if !os(visionOS)
            // visionOS has no system translation popover; Phase 33 decides its reader (D-22).
            .translationPresentation(
                isPresented: $translation.isPresented,
                text: translation.text,
                attachmentAnchor: .rect(.rect(translation.anchor))
            )
            .environment(\.layoutDirection, uiLayoutDirection)
            #endif
            .onGeometryChange(for: CGSize.self, of: \.size) {
                size = $0
            }
    }

    @ViewBuilder
    private func liveTextContent(translatedPage: LiveTextTranslatedPage?) -> some View {
        Canvas { context, canvasSize in
            context.fill(
                Path(CGRect(origin: .zero, size: canvasSize)),
                with: .color(.black.opacity(0.1))
            )
            guard size != .zero else { return }

            let tuples: [(UUID, Path)] = liveTextGroups
                .flatMap { group in
                    group.blocks.map { block in
                        (group.id, block)
                    }
                }
                .map { (id, block) in
                    let expandingSize = 4.0
                    let bounds = block.bounds
                    let topLeft = bounds.topLeft * size
                    let rect = CGRect(
                        x: 0, y: 0,
                        width: bounds.getWidth(size) + expandingSize * 2,
                        height: bounds.getHeight(size) + expandingSize * 2)

                    let path = Path(roundedRect: rect, cornerRadius: bounds.getHeight(size) / 5)
                        .applying(CGAffineTransform(rotationAngle: block.bounds.getRadian(size)))
                        .offsetBy(dx: topLeft.x - expandingSize, dy: topLeft.y - expandingSize)
                    return (id, path)
                }
            context.withCGContext { cgContext in
                tuples.forEach { (_, path) in
                    cgContext.setFillColor(.init(red: 255, green: 255, blue: 255, alpha: 1))
                    cgContext.setShadow(
                        offset: .zero, blur: 15,
                        color: .init(red: 0, green: 0, blue: 0, alpha: 0.3)
                    )
                    cgContext.addPath(path.cgPath)
                    cgContext.drawPath(using: .fill)
                }
            }
            context.blendMode = .destinationOut
            tuples.forEach { (_, path) in
                context.fill(path, with: .color(.red))
                context.stroke(path, with: .color(.red))
            }

            if let focusedLiveTextGroup = focusedLiveTextGroup {
                context.blendMode = .copy
                tuples.forEach { (groupUUID, path) in
                    if groupUUID == focusedLiveTextGroup.id {
                        context.stroke(
                            path, with: .color(.accentColor.opacity(0.6)),
                            style: .init(lineWidth: 10)
                        )
                    }
                }
                context.blendMode = .destinationOut
                tuples.forEach { (groupUUID, path) in
                    if groupUUID == focusedLiveTextGroup.id {
                        context.fill(path, with: .color(.accentColor))
                    }
                }
            }
        }
        // A translated page covers its lettering with the translations instead of highlighting it;
        // the tap targets stay, so a tap still opens the system's translation of the whole group.
        .opacity(translatedPage == nil ? 1 : 0)
        .overlay {
            if let translatedPage {
                Canvas { context, canvasSize in
                    LiveTextTranslationRenderer.draw(
                        translatedPage,
                        focusedGroupID: focusedLiveTextGroup?.id,
                        focusColor: .accentColor,
                        in: context,
                        size: canvasSize
                    )
                }
                .transition(.opacity)
            }
        }
        .overlay {
            if size != .zero {
                ForEach(liveTextGroups) { textGroup in
                    let frame = frame(of: textGroup)
                    Color.clear
                        .contentShape(.rect)
                        .gesture(
                            PageTapGesture(
                                coordinateSpace: NamedCoordinateSpace.readerSurface,
                                doubleTap: { readerZoom?(at: $0) },
                                singleTap: { _ in activate(textGroup, in: frame) }
                            )
                        )
                        .interactiveHover(.highlight, in: .rect(cornerRadius: 8, style: .continuous))
                        .liveTextIBeamCursor()
                        #if os(macOS)
                        .background {
                            if hoveredGroupID == textGroup.id {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.accentColor.opacity(0.16))
                            }
                        }
                        .onHover { hovering in
                            if hovering {
                                hoveredGroupID = textGroup.id
                            } else if hoveredGroupID == textGroup.id {
                                hoveredGroupID = nil
                            }
                        }
                        #endif
                        .accessibilityLabel(textGroup.text)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { activate(textGroup, in: frame) }
                        .frame(width: frame.width, height: frame.height)
                        .position(x: frame.midX, y: frame.midY)
                }
            }
        }
    }
}

// MARK: Translation
extension LiveTextView {
    /// A tap on `group`: focuses it and presents its translation, unless one is showing.
    private func activate(_ group: LiveTextGroup, in frame: CGRect) {
        guard !translation.isPresented else { return }
        tapAction(group)
        translation.present(group.text, anchoredAt: frame)
    }

    /// The group's rectangle in the view's own coordinates.
    private func frame(of group: LiveTextGroup) -> CGRect {
        CGRect(
            x: group.minX * size.width, y: group.minY * size.height,
            width: group.width * size.width, height: group.height * size.height
        )
    }
}

/// The system's translation of one Live Text group: what it translates, where it is anchored, and whether it is
/// showing. A tap while it is showing starts nothing.
struct LiveTextTranslationPresentation: Equatable {
    var isPresented = false
    private(set) var text = ""
    private(set) var anchor = CGRect.zero

    /// Starts presenting `text` anchored at `anchor`, and returns whether it did: not while a translation is
    /// showing, and not for a text that is empty once emoji, which the translation cannot read, are left out.
    @discardableResult
    mutating func present(_ text: String, anchoredAt anchor: CGRect) -> Bool {
        let translatable = Self.translatableText(text)
        guard !isPresented, !translatable.isEmpty else { return false }
        self.text = translatable
        self.anchor = anchor
        isPresented = true
        return true
    }

    static func translatableText(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter({ !$0.properties.isEmojiPresentation })))
    }
}

// MARK: Definition
private func * (lhs: CGPoint, rhs: CGSize) -> CGPoint {
    .init(x: lhs.x * rhs.width, y: lhs.y * rhs.height)
}
