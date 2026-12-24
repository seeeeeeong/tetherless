import Foundation
import Testing
import TetherlessCore

@testable import TetherlessMenu

@MainActor
struct PanelModelTests {
    private let service: FakeService

    init() throws {
        service = try FakeService(state: "on")
    }

    @Test func followsTheService() throws {
        let model = PanelModel(service: service.service)
        #expect(model.message == .on)
        try service.report("blocked")
        model.refresh()
        #expect(model.message == .blocked)
    }

    @Test func pausesTheService() {
        let model = PanelModel(service: service.service)
        model.setAutomatic(false)
        #expect(!model.isAutomatic)
        #expect(service.service.isPaused)
        model.setAutomatic(true)
        #expect(model.isAutomatic)
    }

    @Test func cannotBeSwitchedWithoutTheService() throws {
        let model = PanelModel(service: service.service)
        #expect(model.canBeSwitched)
        try service.report("unknown")
        model.refresh()
        #expect(!model.canBeSwitched)
        #expect(!model.isAutomatic)
    }

    @Test func noticesThatThePhoneHasNoInternet() async {
        let model = PanelModel(service: service.service, reachesInternet: { false })
        await model.checkInternet()
        #expect(model.message == .noInternet)
    }

    @Test func forgetsTheInternetCheckWhenTheConnectionChanges() async throws {
        let model = PanelModel(service: service.service, reachesInternet: { false })
        await model.checkInternet()
        try service.report("other-network")
        model.refresh()
        try service.report("on")
        model.refresh()
        #expect(model.message == .on)
    }

    @Test func forgetsTheInternetCheckWhenThePanelCloses() async {
        let model = PanelModel(service: service.service, reachesInternet: { false })
        await model.checkInternet()
        model.forgetInternet()
        #expect(model.message == .on)
    }

    @Test func checksTheInternetOnlyThroughThePhone() async throws {
        try service.report("other-network")
        let model = PanelModel(service: service.service, reachesInternet: { false })
        await model.checkInternet()
        #expect(model.hasInternet == nil)
    }
}
