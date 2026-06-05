import SwiftUI
import TokenBarCore

@main
struct TokenBarApp: App {
    var body: some Scene {
        MenuBarExtra {
            Text("TokenBar")
                .padding()
                .frame(width: 380, height: 520)
        } label: {
            Label("TokenBar", systemImage: "gauge.with.dots.needle.67percent")
        }
        .menuBarExtraStyle(.window)
    }
}
