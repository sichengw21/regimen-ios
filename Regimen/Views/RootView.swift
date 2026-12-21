import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(StackController.self) private var stack
    @State private var tab: RootTab = .today

    var body: some View {
        TabView(selection: $tab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max") }
                .tag(RootTab.today)

            StackView()
                .tabItem { Label("Stack", systemImage: "square.stack") }
                .tag(RootTab.stack)
        }
        .toolbarBackground(RegimenColor.canvas, for: .tabBar)
        .overlay(alignment: .top) {
            if let lastError = stack.lastError {
                HStack(alignment: .top, spacing: 12) {
                    InlineNotice(text: lastError)
                    Button("Dismiss") {
                        stack.lastError = nil
                    }
                    .font(RegimenType.footnote.weight(.semibold))
                    .foregroundStyle(RegimenColor.ink)
                    .buttonStyle(RegimenPressStyle())
                }
                .padding(14)
                .background(RegimenColor.tile, in: RoundedRectangle(cornerRadius: RegimenSpace.tileRadius, style: .continuous))
                .padding(.horizontal, RegimenSpace.screenInset)
                .padding(.top, 8)
            }
        }
        .onAppear {
            stack.bootstrap(context: context)
        }
    }
}

enum RootTab: Hashable {
    case today
    case stack
}
