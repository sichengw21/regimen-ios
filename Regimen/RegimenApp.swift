import SwiftUI
import SwiftData

@main
struct RegimenApp: App {
    @State private var stack = StackController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(stack)
                .tint(RegimenColor.pine)
        }
        .modelContainer(for: SupplementBottle.self)
    }
}
