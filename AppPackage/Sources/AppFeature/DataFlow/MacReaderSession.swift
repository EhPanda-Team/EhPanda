import AppModels
import ComposableArchitecture
import DownloadsFeature
import FavoritesFeature
import GalleryFeature
import HomeFeature
import ReadingFeature
import SearchFeature
import SettingFeature

enum MacReaderHostMode: Equatable, Sendable {
    case inWindow
    case standaloneWindow
}

@Reducer
struct MacReaderSessionReducer {
    @ObservableState
    struct State: Identifiable, Equatable, Sendable {
        let id: String
        var reader: ReadingReducer.State

        init(reader: ReadingReducer.State) {
            self.id = reader.gallery.id
            self.reader = reader
        }
    }

    enum Action {
        case reader(ReadingReducer.Action)
    }

    var body: some Reducer<State, Action> {
        Scope(\.reader, action: \.reader, ReadingReducer.init)
    }
}

typealias MacReaderSession = MacReaderSessionReducer.State

extension AppReducer {
    func openMacReader(_ readingState: ReadingReducer.State, state: inout State) -> Effect<Action> {
        let gid = readingState.gallery.id
        guard !gid.isEmpty else { return .none }

        var effects = [Effect<Action>]()
        if state.macReaderSessions[id: gid] != nil {
            if let requestedPage = readingState.explicitStartPage {
                effects.append(
                    .send(.macReaderSession(.element(id: gid, action: .reader(.turn(toPage: requestedPage)))))
                )
            }
        } else {
            var sanitized = readingState
            sanitized.explicitStartPage = nil
            state.macReaderSessions.append(MacReaderSession(reader: sanitized))
            effects.append(.send(.macReaderSession(.element(id: gid, action: .reader(.onPresented)))))
        }

        switch state.macReaderHostMode {
        case .inWindow:
            if let previousID = state.activeInWindowReaderID, previousID != gid {
                effects.append(.send(.closeMacReader(id: previousID)))
            }
            state.activeInWindowReaderID = gid

        case .standaloneWindow:
            state.activeInWindowReaderID = nil
            state.pendingMacWindowRequest = .reader(gid: gid)
        }

        return effects.isEmpty ? .none : .merge(effects)
    }

    func handleCloseMacReader(id: String, state: inout State) -> Effect<Action> {
        if state.activeInWindowReaderID == id {
            state.activeInWindowReaderID = nil
        }
        guard state.macReaderSessions[id: id] != nil else { return .none }
        return .send(.macReaderSession(.element(id: id, action: .reader(.onPerformDismiss))))
    }

    func closeActiveInWindowReaderEffect(state: inout State) -> Effect<Action> {
        guard let activeID = state.activeInWindowReaderID else { return .none }
        state.activeInWindowReaderID = nil
        guard state.macReaderSessions[id: activeID] != nil else { return .none }
        return .send(.macReaderSession(.element(id: activeID, action: .reader(.onPerformDismiss))))
    }

    func finishClosingMacReader(id: String, state: inout State) -> Effect<Action> {
        state.macReaderSessions.remove(id: id)
        if state.activeInWindowReaderID == id {
            state.activeInWindowReaderID = nil
        }
        let refreshEffects = refreshGalleryProgressEffects(forGID: id, state: state)
        return refreshEffects.isEmpty ? .none : .merge(refreshEffects)
    }

    func macReaderFlushEffects(_ state: State) -> [Effect<Action>] {
        state.macReaderSessions.map { session in
            .send(.macReaderSession(.element(id: session.id, action: .reader(.flushReadingProgress))))
        }
    }

    private func refreshGalleryProgressEffects(forGID gid: String, state: State) -> [Effect<Action>] {
        var effects = [Effect<Action>]()

        for id in state.homeState.path.ids {
            if case .gallery(.gallery(let detail)) = state.homeState.path[id: id], detail.gid == gid {
                effects.append(
                    .send(.home(.path(.element(id: id, action: .gallery(.gallery(.refreshReadingProgress))))))
                )
            }
        }
        for id in state.searchRootState.path.ids {
            if case .gallery(.gallery(let detail)) = state.searchRootState.path[id: id], detail.gid == gid {
                effects.append(
                    .send(.searchRoot(.path(.element(id: id, action: .gallery(.gallery(.refreshReadingProgress))))))
                )
            }
        }
        for id in state.settingState.path.ids {
            if case .gallery(.gallery(let detail)) = state.settingState.path[id: id], detail.gid == gid {
                effects.append(
                    .send(.setting(.path(.element(id: id, action: .gallery(.gallery(.refreshReadingProgress))))))
                )
            }
        }
        for id in state.favoritesState.path.ids {
            if case .gallery(let detail) = state.favoritesState.path[id: id], detail.gid == gid {
                effects.append(.send(.favorites(.path(.element(id: id, action: .gallery(.refreshReadingProgress))))))
            }
        }
        for id in state.downloadsState.path.ids {
            if case .gallery(let detail) = state.downloadsState.path[id: id], detail.gid == gid {
                effects.append(.send(.downloads(.path(.element(id: id, action: .gallery(.refreshReadingProgress))))))
            }
        }

        appendMacBrowseRefreshEffects(
            forGID: gid,
            path: state.macBrowseState.frontPagePath,
            embed: { .macBrowse(.frontPagePath(.element(id: $0, action: .gallery($1)))) },
            into: &effects
        )
        appendMacBrowseRefreshEffects(
            forGID: gid,
            path: state.macBrowseState.popularPath,
            embed: { .macBrowse(.popularPath(.element(id: $0, action: .gallery($1)))) },
            into: &effects
        )
        appendMacBrowseRefreshEffects(
            forGID: gid,
            path: state.macBrowseState.watchedPath,
            embed: { .macBrowse(.watchedPath(.element(id: $0, action: .gallery($1)))) },
            into: &effects
        )
        appendMacBrowseRefreshEffects(
            forGID: gid,
            path: state.macBrowseState.toplistsPath,
            embed: { .macBrowse(.toplistsPath(.element(id: $0, action: .gallery($1)))) },
            into: &effects
        )
        appendMacBrowseRefreshEffects(
            forGID: gid,
            path: state.macBrowseState.historyPath,
            embed: { .macBrowse(.historyPath(.element(id: $0, action: .gallery($1)))) },
            into: &effects
        )

        if let sheet = state.presentationState.gallery {
            if sheet.gallery.gid == gid {
                effects.append(.send(.presentation(.gallery(.presented(.gallery(.refreshReadingProgress))))))
            }
            if let id = sheet.path.galleryID(forGID: gid) {
                let action: GallerySheetReducer.Action = .path(
                    .element(id: id, action: .gallery(.refreshReadingProgress))
                )
                effects.append(.send(.presentation(.gallery(.presented(action)))))
            }
        }

        return effects
    }

    private func appendMacBrowseRefreshEffects(
        forGID gid: String,
        path: StackState<GalleryPath.State>,
        embed: (StackElementID, GalleryReducer.Action) -> Action,
        into effects: inout [Effect<Action>]
    ) {
        for id in path.ids {
            if case .gallery(let detail) = path[id: id], detail.gid == gid {
                effects.append(.send(embed(id, .refreshReadingProgress)))
            }
        }
    }
}
