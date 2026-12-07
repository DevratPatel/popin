import SwiftUI

@main
struct PopinApp: App {
    @State private var store = DemoStore()
    @State private var selectedTab = 0
    @State private var showComposer = false
    @State private var requestedPassportPage: Int?

    var body: some Scene {
        WindowGroup {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    InviteLibraryView(store: store, onCreate: { showComposer = true }) { event in
                        requestedPassportPage = store.placedStamps.first { $0.id == event.id }?.placement.page
                        selectedTab = 1
                    }
                }
                .tabItem { Label("Invite", systemImage: "envelope") }
                .tag(0)

                NavigationStack {
                    PassportView(store: store, requestedPage: $requestedPassportPage) { selectedTab = 0 }
                }
                .tabItem { Label("Passport", systemImage: "book.closed") }
                .tag(1)
            }
            .tint(selectedTab == 1 ? PopinTheme.passportAccent : PopinTheme.accent)
            .preferredColorScheme(selectedTab == 1 ? .light : .dark)
            .sheet(isPresented: $showComposer) { InviteComposer(store: store) }
        }
    }
}
