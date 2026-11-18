import SwiftUI

/// Decides what to show: the sign-in screen, or the main app in a layout
/// that fits the device.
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
            if !appState.isSignedIn {
                SignInView()
            } else if horizontalSizeClass == .compact {
                PhoneTabView()
            } else {
                IPadSplitView()
            }
        }
        .animation(.default, value: appState.isSignedIn)
        // One shared sheet for Add/Edit Review, reachable from any screen.
        .sheet(item: $appState.reviewTarget) { target in
            ReviewFormView(dishID: target.dishID)
        }
    }
}

#Preview("Signed in") {
    RootView().environment(AppState.preview)
}

#Preview("Signed out") {
    RootView().environment(AppState(isSignedIn: false))
}
