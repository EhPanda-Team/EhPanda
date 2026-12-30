import AppModels
import Observation
import SwiftUI

@Observable
@MainActor
final class GestureHandler {
    var containerSize: CGSize = .zero
    var scaleAnchor: UnitPoint = .center
    var scale: Double = 1
    var offset: CGSize = .zero
    var contentWidthFraction: Double = 1 {
        didSet {
            correctOffset()
        }
    }
    @ObservationIgnored
    private var baseScale: Double = 1
    @ObservationIgnored
    private var isMagnifying = false
    @ObservationIgnored
    private var newOffset: CGSize = .zero

    private var clampedContentWidthFraction: Double {
        let lower = Double(Setting.landscapePageWidthRange.lowerBound) / 100
        let upper = Double(Setting.landscapePageWidthRange.upperBound) / 100
        return min(max(contentWidthFraction, lower), upper)
    }

    func edgeWidth(xAxis: Double) -> Double {
        let width = containerSize.width
        guard width > 0 else { return 0 }
        let fraction = clampedContentWidthFraction
        if fraction >= 1 {
            let marginW = width * (scale - 1) / 2
            let leadingMargin = scaleAnchor.x / 0.5 * marginW
            let trailingMargin = (1 - scaleAnchor.x) / 0.5 * marginW
            return min(max(xAxis, -trailingMargin), leadingMargin)
        }
        let contentWidth = width * fraction
        let left0 = (width - contentWidth) / 2
        let right0 = (width + contentWidth) / 2
        let anchorX = scaleAnchor.x * width
        let leftScaled = anchorX + (left0 - anchorX) * scale
        let rightScaled = anchorX + (right0 - anchorX) * scale
        if contentWidth * scale <= width {
            return (width - (leftScaled + rightScaled)) / 2
        }
        return min(max(xAxis, width - rightScaled), -leftScaled)
    }
    func edgeHeight(yAxis: Double) -> Double {
        let marginH = containerSize.height * (scale - 1) / 2
        let topMargin = scaleAnchor.y / 0.5 * marginH
        let bottomMargin = (1 - scaleAnchor.y) / 0.5 * marginH
        return min(max(yAxis, -bottomMargin), topMargin)
    }
    private func correctOffset() {
        offset.width = edgeWidth(xAxis: offset.width)
        offset.height = edgeHeight(yAxis: offset.height)
    }
    func correctScaleAnchor(point: CGPoint) {
        guard containerSize.width > 0, containerSize.height > 0 else {
            scaleAnchor = .center
            return
        }
        let fraction = clampedContentWidthFraction
        let minX = (1 - fraction) / 2
        let maxX = (1 + fraction) / 2
        let xAxis = min(maxX, max(minX, point.x / containerSize.width))
        let yAxis = min(1, max(0, point.y / containerSize.height))
        scaleAnchor = .init(x: xAxis, y: yAxis)
    }
    private func setOffset(_ offset: CGSize) {
        self.offset = offset
        correctOffset()
    }
    private func setScale(scale: Double, maximum: Double) {
        let clampedMaximum = max(maximum, 1)
        self.scale = min(max(scale, 1), clampedMaximum)
        correctOffset()
    }

    func onSingleTapGestureEnded(
        location: CGPoint,
        readingDirection: ReadingDirection,
        setPageIndexOffsetAction: @escaping (Int) -> Void,
        toggleShowsPanelAction: @escaping () -> Void
    ) {
        guard readingDirection != .vertical else {
            toggleShowsPanelAction()
            return
        }
        let rightToLeft = readingDirection == .rightToLeft
        if location.x < containerSize.width * 0.2 {
            setPageIndexOffsetAction(rightToLeft ? 1 : -1)
        } else if location.x > containerSize.width * (1 - 0.2) {
            setPageIndexOffsetAction(rightToLeft ? -1 : 1)
        } else {
            toggleShowsPanelAction()
        }
    }

    func onDoubleTapGestureEnded(location: CGPoint, scaleMaximum: Double, doubleTapScale: Double) {
        let newScale = scale == 1 ? doubleTapScale : 1
        correctScaleAnchor(point: location)
        newOffset = .zero
        setOffset(.zero)
        setScale(scale: newScale, maximum: scaleMaximum)
    }

    func onMagnifyGestureChanged(value: Double, anchor: UnitPoint, scaleMaximum: Double) {
        if !isMagnifying {
            baseScale = scale
            isMagnifying = true
        }
        scaleAnchor = anchor
        setScale(scale: value * baseScale, maximum: scaleMaximum)
    }

    func onMagnifyGestureEnded(value: Double, anchor: UnitPoint, scaleMaximum: Double) {
        onMagnifyGestureChanged(value: value, anchor: anchor, scaleMaximum: scaleMaximum)
        if value * baseScale - 1 < 0.01 {
            setScale(scale: 1, maximum: scaleMaximum)
            newOffset = .zero
            setOffset(.zero)
        }
        baseScale = scale
        isMagnifying = false
    }

    func resetZoom() {
        scale = 1
        baseScale = 1
        isMagnifying = false
        offset = .zero
        newOffset = .zero
        scaleAnchor = .center
    }

    func onDragGestureChanged(value: DragGesture.Value) {
        guard scale > 1 else { return }
        let newX = value.translation.width + newOffset.width
        let newY = value.translation.height + newOffset.height
        let newOffsetW = edgeWidth(xAxis: newX)
        let newOffsetH = edgeHeight(yAxis: newY)
        setOffset(.init(width: newOffsetW, height: newOffsetH))
    }

    func onDragGestureEnded(value: DragGesture.Value) {
        onDragGestureChanged(value: value)
        if scale > 1 {
            newOffset.width = offset.width
            newOffset.height = offset.height
        }
    }

    static func trackpadPanDelta(
        deltaX: Double,
        deltaY: Double,
        hasPreciseDeltas: Bool
    ) -> CGSize {
        let multiplier: Double = hasPreciseDeltas ? 1 : 12
        return CGSize(width: deltaX * multiplier, height: deltaY * multiplier)
    }

    func onTrackpadPan(delta: CGSize) {
        guard scale > 1 else { return }
        let newX = edgeWidth(xAxis: offset.width + delta.width)
        let newY = edgeHeight(yAxis: offset.height + delta.height)
        setOffset(.init(width: newX, height: newY))
        newOffset = offset
    }

}
