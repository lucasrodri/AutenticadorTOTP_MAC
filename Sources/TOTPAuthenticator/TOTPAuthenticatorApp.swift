import AppKit
import SwiftUI

@main
struct TOTPAuthenticatorApp: App {
    @StateObject private var store = AccountsStore()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .frame(minWidth: 720, minHeight: 560)
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .help) {
                Button("Sobre segurança") {
                    NSWorkspace.shared.open(URL(string: "https://datatracker.ietf.org/doc/html/rfc6238")!)
                }
            }
        }
    }
}
