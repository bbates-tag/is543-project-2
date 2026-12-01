import SwiftUI

@main
struct DishReviewApp: App {
    /// The app owns the one AppState. `@State` keeps it alive for the life of
    /// the app (SwiftUI won't recreate it when the App struct is rebuilt).
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                // `.environment(_:)` puts the object into the environment so
                // every view below can read it with
                // `@Environment(AppState.self)`.
                .environment(appState)
                // `.task` starts async work when the view appears and cancels
                // it when the view goes away. This loop restores the saved
                // session on launch and then follows sign-in / sign-out.
                .task { await appState.listenForAuthChanges() }
        }
    }
}
