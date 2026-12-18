import Foundation
import Testing
@testable import VolumeButtonClient

struct VolumeButtonClientTests {
    @Test
    func noopReportsUnavailableAndFinishesImmediately() async {
        let client = VolumeButtonClient.noop
        #expect(client.isAvailable() == false)

        var received: [VolumeButtonEvent] = []
        for await event in client.events() {
            received.append(event)
        }
        #expect(received.isEmpty)
    }

    #if os(iOS)
    @Test
    func runtimeResolverRejectsMissingSymbolsSafely() {
        let bogusClass = "_NonExistentVolProbeClass_XYZ"
        let bogusSelector = "_nonExistentVolProbeSelector_xyz:"

        #expect(RuntimeSymbolResolver.hasClass(bogusClass) == false)
        #expect(RuntimeSymbolResolver.classResponds(bogusClass, to: bogusSelector) == false)
        #expect(RuntimeSymbolResolver.instancesRespond(bogusClass, to: bogusSelector) == false)
        #expect(RuntimeSymbolResolver.instancesRespond("NSObject", to: bogusSelector) == false)
        #expect(RuntimeSymbolResolver.classResponds("NSObject", to: bogusSelector) == false)
    }

    @Test
    func actionMapperEmitsOnlyOnBeganStagePhase() {
        #expect(VolumeButtonActionMapper.event(button: 1, stagePhase: 0) == .volumeUp)
        #expect(VolumeButtonActionMapper.event(button: 2, stagePhase: 0) == .volumeDown)
        #expect(VolumeButtonActionMapper.event(button: 1, stagePhase: 2) == nil)
        #expect(VolumeButtonActionMapper.event(button: 2, stagePhase: 2) == nil)
        #expect(VolumeButtonActionMapper.event(button: 99, stagePhase: 0) == nil)
    }
    #endif

    @Test
    func liveStreamCancellationTerminatesCleanly() async {
        let task = Task {
            for await _ in VolumeButtonClient.live.events() {}
        }
        await Task.yield()
        task.cancel()
        await task.value
    }
}
