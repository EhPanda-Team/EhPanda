import AppFeature
import SwiftUI

@main struct EhPandaApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #else
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif

    var body: some Scene {
        #if os(macOS)
        let isFirstLaunchComplete = appDelegate.launch.isFirstLaunchComplete

        Window("EhPanda", id: MacWindowSceneID.main) {
            MacMainWindowRootView(launch: appDelegate.launch)
        }
        .defaultSize(width: 1280, height: 800)
        .defaultLaunchBehavior(isFirstLaunchComplete ? .presented : .suppressed)
        .handlesExternalEvents(matching: isFirstLaunchComplete ? ["*"] : [])
        .commands {
            MacCommands(launch: appDelegate.launch)
        }

        Window("EhPanda", id: MacWindowSceneID.firstLaunch) {
            MacFirstLaunchWindowRootView(launch: appDelegate.launch)
        }
        .defaultSize(width: 640, height: 660)
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(isFirstLaunchComplete ? .suppressed : .presented)
        .handlesExternalEvents(matching: isFirstLaunchComplete ? [] : ["*"])

        Settings {
            MacSettingsWindowRootView(launch: appDelegate.launch)
        }
        .defaultSize(width: 800, height: 720)

        Window(MacWindowTitle.login, id: MacWindowSceneID.login) {
            MacLoginWindowRootView(launch: appDelegate.launch)
        }
        .defaultSize(width: 480, height: 600)
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)

        Window(MacWindowTitle.error, id: MacWindowSceneID.errorInfo) {
            MacErrorInfoWindowRootView(launch: appDelegate.launch)
        }
        .defaultSize(width: 520, height: 460)
        .defaultLaunchBehavior(.suppressed)

        Window(MacWindowTitle.newDawn, id: MacWindowSceneID.newDawn) {
            MacNewDawnWindowRootView(launch: appDelegate.launch)
        }
        .defaultSize(width: 480, height: 540)
        .windowStyle(.hiddenTitleBar)
        .defaultLaunchBehavior(.suppressed)

        WindowGroup(id: MacWindowSceneID.reader, for: String.self) { $gid in
            MacReaderWindowRootView(launch: appDelegate.launch, gid: gid)
        }
        .defaultSize(width: 1100, height: 780)
        .windowStyle(.hiddenTitleBar)
        .defaultLaunchBehavior(.suppressed)
        #else
        WindowGroup {
            RootView(launch: appDelegate.launch)
        }
        #endif
    }
}
