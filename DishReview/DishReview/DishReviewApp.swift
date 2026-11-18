import SwiftUI

@main
struct DishReviewApp: App {
    /// The app owns the one AppState. `@State` keeps it alive for the life of
    /// the app (SwiftUI won't recreate it when the App struct is rebuilt).
    @State private var appState: AppState = {
        let state = AppState()
        state.applyLaunchArguments() // screenshot seeding, see AppState.swift
        return state
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                // `.environment(_:)` puts the object into the environment so
                // every view below can read it with
                // `@Environment(AppState.self)` — no need to pass it through
                // each initializer by hand.
                .environment(appState)
        }
    }
}
