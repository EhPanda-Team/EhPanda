import AppModels
import ComposableArchitecture
import SwiftUI

// MARK: Gesture
extension ReadingView {
    /// The reader's tap on its pages: the page zones and the panel on a single tap, the zoom on a double tap.
    var tapGesture: some Gesture {
        PageTapGesture(
            coordinateSpace: .local,
            doubleTap: zoom(at:),
            singleTap: { location in
                gestureHandler.onSingleTapGestureEnded(
                    location: location,
                    readingDirection: store.readingSetting.readingDirection,
                    setPageIndexOffsetAction: {
                        // The offset sign arrives RTL-corrected from GestureHandler
                        // (`onSingleTapGestureEnded`) — no re-inversion here.
                        turnPage(by: $0)
                    },
                    toggleShowsPanelAction: { store.send(.toggleShowsPanel) }
                )
            }
        )
    }
    func zoom(at location: CGPoint) {
        gestureHandler.onDoubleTapGestureEnded(
            location: location,
            scaleMaximum: store.setting.maximumScaleFactor,
            doubleTapScale: store.setting.doubleTapScaleFactor
        )
    }
    var magnificationGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                closeSwipeController.cancel()
                gestureHandler.onMagnifyGestureChanged(
                    value: value.magnification,
                    anchor: value.startAnchor,
                    scaleMaximum: store.setting.maximumScaleFactor
                )
            }
            .onEnded { value in
                gestureHandler.onMagnifyGestureEnded(
                    value: value.magnification,
                    anchor: value.startAnchor,
                    scaleMaximum: store.setting.maximumScaleFactor
                )
            }
    }
    var dragGesture: some Gesture {
        DragGesture(minimumDistance: .zero, coordinateSpace: .local)
            .onChanged(gestureHandler.onDragGestureChanged)
            .onEnded(gestureHandler.onDragGestureEnded)
    }
    var controlPanelDismissGesture: some Gesture {
        DragGesture().onEnded {
            gestureHandler.onControlPanelDismissGestureEnded(
                value: $0, dismissAction: { store.send(.onPerformDismiss) }
            )
        }
    }

    // The assistive zoom (VoiceOver's zoom rotor, Voice Control's "zoom in / out") is the reader's
    // double tap, which already toggles between 1 and `doubleTapScaleFactor` at a point. The
    // direction guard is what keeps the toggle honest: "zoom in" only fires unzoomed, "zoom out"
    // only zoomed, so neither can land on the opposite side. Continuous pinch steps are not
    // replayed on purpose — stepping the magnify handler would need its own step and clamping
    // arithmetic, a second zoom path beside the gesture's.
    func performAccessibilityZoom(_ action: AccessibilityZoomGestureAction) {
        switch action.direction {
        case .zoomIn:
            guard gestureHandler.scale == 1 else { return }
        case .zoomOut:
            guard gestureHandler.scale > 1 else { return }
        }
        zoom(at: action.point)
    }
}

// MARK: Page tap
/// A tap on a page: a double tap zooms, and a single tap does `singleTap` once the double tap has failed. The
/// reader's own tap and the taps of the controls drawn over a page (the Live Text groups) are this one gesture,
/// built with the same double tap, so a control answers a single tap itself and a double tap on it still zooms.
///
/// A control over a page carries this gesture rather than being a `Button`: inside the page's double-tap-or-single
/// tap, a `Button` never received the touch (measured on a simulator: the page's single tap fired instead, and
/// with the double tap taken out of the page's gesture the `Button` fired). A gesture on the control itself is
/// nearer the touch, so it takes the touch from the page's and decides it alone.
struct PageTapGesture: Gesture {
    let coordinateSpace: any CoordinateSpaceProtocol
    let doubleTap: (CGPoint) -> Void
    let singleTap: (CGPoint) -> Void

    var body: some Gesture {
        ExclusiveGesture(
            SpatialTapGesture(count: 2, coordinateSpace: coordinateSpace)
                .onEnded { doubleTap($0.location) },
            SpatialTapGesture(count: 1, coordinateSpace: coordinateSpace)
                .onEnded { singleTap($0.location) }
        )
    }
}

extension NamedCoordinateSpace {
    /// The reader's surface, the space the zoom reads its anchor in: the one the reader's own tap reports in.
    static var readerSurface: NamedCoordinateSpace { .named("readerSurface") }
}

/// The reader's zoom at a point of its surface, for the controls over a page whose double tap must still zoom.
///
/// It reads the reader's store and gesture handler, which are the same objects for the reader's life, so any two
/// values do the same: they compare equal, and a control is not redrawn for a new one.
struct ReaderZoom: Equatable {
    let zoom: @MainActor (CGPoint) -> Void

    static func == (_: Self, _: Self) -> Bool { true }

    @MainActor
    func callAsFunction(at point: CGPoint) {
        zoom(point)
    }
}

extension EnvironmentValues {
    @Entry var readerZoom: ReaderZoom?
}
