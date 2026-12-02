import SwiftUI

/// Decides what to show: a setup message, a launch spinner, the sign-in
/// screen, or the main app in a layout that fits the device.
struct RootView: View {
    @Environment(AppState.self) private var appState

    /// Size classes describe roughly how much room we have:
    /// - `.compact` width: iPhone in portrait (and iPad in narrow Slide Over / split-screen)
    /// - `.regular` width: iPad full screen, big iPhones in landscape
    /// Reading it from the environment means SwiftUI re-runs `body` if it
    /// changes (e.g. the user resizes the iPad window), so the layout adapts live.
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        // `@Bindable` lets us make bindings (`$appState.reviewTarget`) to
        // properties of an @Observable object we got from the environment.
        @Bindable var appState = appState

        Group {
            if !appState.isConfigured {
                ContentUnavailableView(
                    "Supabase isn't configured",
                    systemImage: "key.slash",
                    description: Text("Copy WhatsGood/Secrets.example.plist to WhatsGood/WhatsGood/Secrets.plist, fill in your project URL and publishable key, and rebuild."))
            } else {
                switch appState.authStatus {
                case .restoring:
                    // Shown for a moment at launch while the saved session is read.
                    ProgressView("Loading…")
                case .signedOut:
                    SignInView()
                case .signedIn:
                    Group {
                        if horizontalSizeClass == .compact {
                            PhoneTabView()
                        } else {
                            IPadSplitView()
                        }
                    }
                    // Search Apple Maps for nearby restaurants. `id:` re-runs
                    // the search (cancelling the old one) when the location,
                    // distance filter, or search text changes.
                    .task(id: appState.placeQuery) { await appState.searchPlaces() }
                }
            }
        }
        .animation(.default, value: appState.authStatus)
        // One shared sheet for Add/Edit Review, reachable from any screen.
        .sheet(item: $appState.reviewTarget) { target in
            ReviewFormView(dishID: target.dishID)
        }
        // And one for Add/Edit Dish.
        .sheet(item: $appState.dishFormTarget) { target in
            DishFormView(target: target)
        }
        // Errors from actions that don't have their own form to show them in.
        .alert("Something went wrong",
               isPresented: Binding(get: { appState.alertMessage != nil },
                                    set: { if !$0 { appState.alertMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(appState.alertMessage ?? "")
        }
    }
}

#Preview("Signed in") {
    RootView().environment(AppState.preview)
}
