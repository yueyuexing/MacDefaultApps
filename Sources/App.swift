import SwiftUI

final class Startup: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
@main struct DefaultsApp: App {
    @NSApplicationDelegateAdaptor(Startup.self) private var delegate
    @StateObject var model = Manager()
    var body: some Scene {
        Window("默认应用管理器", id: "main") {
            WorkspaceView(m: model).environment(\.locale, Locale(identifier: "zh_CN"))
        }.defaultSize(width: 1000, height: 675).windowResizability(.contentMinSize)
    }
}
