import SwiftUI

@main
struct LugerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorStop(.dark)
        }
    }
}

private extension View {
    func preferredColorStop(_ scheme: ColorScheme) -> some View {
        self.preferredColorScheme(scheme)
    }
}
