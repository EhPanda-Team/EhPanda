@testable import AppComponents
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct WindowDeviceReadingTests {
    /// UIKit reports a hinge to an iPad too, which once turned its Library into the phone layout.
    @Test(arguments: [
        WindowDeviceReading.HingeReport.unknown, .closed, .partiallyOpen, .fullyOpen
    ])
    func aPadStaysAPadWhateverItsHingeReports(report: WindowDeviceReading.HingeReport) {
        var reading = WindowDeviceReading()
        #expect(reading.device(isPad: true) == .pad)

        reading.receive(report)

        #expect(reading.device(isPad: true) == .pad)
    }

    @Test
    func aPhoneWithoutAKnownFoldIsAnOrdinaryPhone() {
        var reading = WindowDeviceReading()
        #expect(reading.device(isPad: false) == .other)

        reading.receive(.unknown)

        #expect(reading.device(isPad: false) == .other)
    }

    @Test(arguments: [
        (WindowDeviceReading.HingeReport.closed, WindowDevice.HingeState.closed),
        (.partiallyOpen, .partiallyOpen),
        (.fullyOpen, .fullyOpen)
    ])
    func aPhoneWithAKnownFoldIsADuo(report: WindowDeviceReading.HingeReport, fold: WindowDevice.HingeState) {
        var reading = WindowDeviceReading()

        reading.receive(report)

        #expect(reading.device(isPad: false) == .duo(fold))
    }

    @Test
    func anUnknownReportKeepsTheLastKnownFold() {
        var reading = WindowDeviceReading()
        reading.receive(.partiallyOpen)

        reading.receive(.unknown)

        #expect(reading.device(isPad: false) == .duo(.partiallyOpen))
    }
}
