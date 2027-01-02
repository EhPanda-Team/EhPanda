import AppModels
public import ComposableArchitecture
public import ReadingFeature

// Shared routing for gallery stacks. `nextScreen` maps a gallery element's delegate action to the
// screen that should be pushed next, so every host appends new elements the same way regardless of
// whether it stacks `GalleryPath` directly or nested under a `.gallery` case.
public enum GalleryNavigation {
    // Kicks off a freshly presented gallery screen: the reducer-side replacement for the screens'
    // former view `onAppear`. A `nil` `id` means `appendGuardingDuplicate` deduped the push, so no
    // new screen was presented and nothing should start. `embed` lifts the scoped action into the
    // host's own `Action`, because hosts nest `GalleryPath` differently (Home and SearchRoot stack it
    // under a `.gallery` case, the others stack it directly).
    public static func presentationEffect<Action>(
        id: StackElementID?,
        screen: GalleryPath.State,
        embed: (StackElementID, GalleryPath.Action) -> Action
    ) -> Effect<Action> {
        guard let id, let action = screen.onPresentedAction else { return .none }
        return .send(embed(id, action))
    }

    public static func nextScreen(for action: GalleryPath.Action) -> GalleryPath.State? {
        switch action {
        case let .gallery(.delegate(delegate)):
            switch delegate {
            case let .pushGallery(gallery, deepLink):
                return .gallery(.init(gallery: gallery, pendingDeepLink: deepLink))
            case let .pushPreviews(gallery, previewConfig, language):
                return .previews(.init(
                    gallery: gallery,
                    previewConfig: previewConfig, language: language
                ))
            case let .pushComments(gid, token, apiKey, galleryURL, comments, scrollCommentID):
                return .comments(.init(
                    gid: gid, token: token, apiKey: apiKey,
                    galleryURL: galleryURL, comments: comments, scrollCommentID: scrollCommentID
                ))
            case .pushGallerySearch(let keyword):
                return .gallerySearch(.init(keyword: keyword))
            case let .pushGalleryInfo(gallery, galleryDetail):
                return .galleryInfo(.init(gallery: gallery, galleryDetail: galleryDetail))
            case .openMacReader, .openLogin:
                return nil
            }

        case let .comments(.delegate(delegate)):
            switch delegate {
            case let .pushGallery(gallery, deepLink):
                return .gallery(.init(gallery: gallery, pendingDeepLink: deepLink))
            case .performedCommentAction, .commentVoted:
                return nil
            }

        case let .gallerySearch(.delegate(.pushGallery(gallery))):
            return .gallery(.init(gallery: gallery))

        case let .gallerySearch(.delegate(.pushHeroGallery(gallery, origin))):
            return .gallery(.init(gallery: gallery, heroOrigin: origin))

        default:
            return nil
        }
    }

    public static func macReaderState(for action: GalleryPath.Action) -> ReadingReducer.State? {
        switch action {
        case .gallery(.delegate(.openMacReader(let readingState))),
             .previews(.delegate(.openMacReader(let readingState))),
             .gallerySearch(.delegate(.openMacReader(let readingState))):
            readingState
        default:
            nil
        }
    }

    public static func requestsLogin(for action: GalleryPath.Action) -> Bool {
        if case .gallery(.delegate(.openLogin)) = action {
            return true
        }
        return false
    }
}

// A stable per-screen identity for suppressing duplicate adjacent pushes. Screens for the same
// destination share a key even when volatile per-init state differs (e.g. the `localPreviewRequestID`
// UUID on detail/previews states), which plain `Equatable` would treat as distinct.
public protocol GalleryRouteIdentifiable {
    var routeKey: String { get }
}

extension StackState where Element: GalleryRouteIdentifiable {
    // Append a screen unless it has the same route key as the current top of the stack, so a rapid
    // double-activation can't push the same detail twice. Only the adjacent element is compared, so
    // legitimate same-gid re-pushes through a deeper screen (Detail → Comments → same Detail) work.
    //
    // Returns the new element's id so a caller practising presentation-driven lifecycle can address
    // the screen it just pushed and start its work. `nil` means the push was deduped: no new screen
    // was presented, so nothing should be kicked off.
    @discardableResult
    public mutating func appendGuardingDuplicate(_ element: Element) -> StackElementID? {
        guard last?.routeKey != element.routeKey else { return nil }
        append(element)
        return ids.last
    }
}

extension GalleryPath.State {
    // The action that starts this screen's work, sent by whichever host just installed the state —
    // the reducer-side replacement for the screens' former view `onAppear`. `nil` means the screen
    // has nothing to start because the pushing context seeds all of its content.
    public var onPresentedAction: GalleryPath.Action? {
        switch self {
        case .gallery:
            return .gallery(.onPresented)
        case .previews:
            return .previews(.onPresented)
        case .comments:
            return .comments(.onPresented)
        case .gallerySearch:
            return .gallerySearch(.onPresented)
        case .galleryInfo:
            // Fully seeded by the pushing context: it renders the gallery and detail it was handed
            // and fetches nothing.
            return nil
        }
    }
}

extension GalleryPath.State: GalleryRouteIdentifiable {
    public var routeKey: String {
        switch self {
        case .gallery(let state):
            return "gallery:\(state.gid)"
        case .previews(let state):
            return "previews:\(state.gid)"
        case .comments(let state):
            return "comments:\(state.gid)"
        case .gallerySearch(let state):
            return "gallerySearch:\(state.keyword)"
        case .galleryInfo(let state):
            return "galleryInfo:\(state.gallery.id)"
        }
    }
}

extension StackState where Element == GalleryPath.State {
    // The id of the pushed `.gallery` element for `gid`, so a comment action performed on a deeper
    // `.comments` screen can refresh the detail it belongs to.
    public func galleryID(forGID gid: String) -> StackElementID? {
        for id in ids {
            guard let element = self[id: id] else { continue }
            if case .gallery(let state) = element, state.gid == gid {
                return id
            }
        }
        return nil
    }

    /// The `(id, action)` that flushes the reading session presented by the top element, if the top
    /// element presents one. Used by the app-level scene-phase router so a background force-quit
    /// persists the active reader's last debounced page from navigation state.
    public var topReadingFlush: (id: StackElementID, action: GalleryPath.Action)? {
        guard let id = ids.last, let action = self[id: id]?.readingFlushAction else { return nil }
        return (id, action)
    }
}

extension GalleryPath.State {
    /// The scoped action that flushes the reading session this gallery screen presents, if any. A
    /// reader is a `.reading` destination of `.gallery`/`.previews`, or the list reader of
    /// `.gallerySearch`. A new gallery screen that can host
    /// a reader must be handled here (and any new *host* of a reader registered in `AppReducer`'s
    /// scene-phase router).
    public var readingFlushAction: GalleryPath.Action? {
        switch self {
        case .gallery(let detail) where detail.destination?.reading != nil:
            return .gallery(.destination(.presented(.reading(.flushReadingProgress))))
        case .previews(let previews) where previews.destination?.reading != nil:
            return .previews(.destination(.presented(.reading(.flushReadingProgress))))
        case .gallerySearch(let gallerySearch):
            return gallerySearch.reading.flushAction.map({ .gallerySearch(.reading($0)) })
        default:
            return nil
        }
    }
}
