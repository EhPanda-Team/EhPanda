import AppModels
import ComposableArchitecture
import VolumeButtonClient

extension ReadingReducer {
    var volumeButtonsReducer: some ReducerOf<Self> {
        Reduce<State, Action> { state, action in
            switch action {
            case .onScenePhaseChanged(let isActive):
                state.isSceneActive = isActive
                return .none

            case .refreshVolumeButtonObservation:
                return volumeButtonObservationEffect(shouldObserve: state.shouldObserveVolumeButtons)

            case .onVolumeButtonPressed(let event):
                guard state.shouldObserveVolumeButtons else {
                    return .none
                }
                state.manualTurnCount &+= 1
                let offset = event == .volumeDown ? 1 : -1
                let currentPage = state.position.displayedPage
                let targetPage = PageHandler().page(
                    turningFrom: currentPage,
                    by: offset,
                    pageCount: state.gallery.pageCount,
                    setting: state.readingSetting,
                    isLandscape: state.layoutIsLandscape ?? false
                )
                guard targetPage != currentPage else {
                    return .none
                }
                return .send(.turn(toPage: targetPage))

            default:
                return .none
            }
        }
    }

    func volumeButtonObservationEffect(shouldObserve: Bool) -> Effect<Action> {
        guard shouldObserve, volumeButtonClient.isAvailable() else {
            return .cancel(id: ReadingCancelID.observeVolumeButtons)
        }
        return .run { [volumeButtonClient] send in
            for await event in volumeButtonClient.events() {
                await send(.onVolumeButtonPressed(event))
            }
        }
        .cancellable(id: ReadingCancelID.observeVolumeButtons, cancelInFlight: true)
    }
}
