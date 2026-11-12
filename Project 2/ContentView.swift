import SwiftUI

// Root of the app: shows the sign-in screens or the tab bar.
struct ContentView: View {
    // @State = a value this view owns. When it changes, SwiftUI redraws the view
    // (similar to useState in React). Placeholder for a real auth session.
    @State private var isSignedIn = false

    // `some View` = "returns one specific View type; let the compiler work out which".
    var body: some View {
        if isSignedIn {
            MainTabView(isSignedIn: $isSignedIn)
        } else {
            // `$isSignedIn` passes a Binding: a two-way reference, so the child can change our value.
            SignInView(isSignedIn: $isSignedIn)
        }
    }
}

struct MainTabView: View {
    // @Binding = a value owned by a parent view that this view can read and write.
    @Binding var isSignedIn: Bool

    var body: some View {
        TabView {
            Tab("Nearby", systemImage: "map") {
                NearbyView()
            }
            Tab("Profile", systemImage: "person") {
                ProfileView(isSignedIn: $isSignedIn)
            }
        }
    }
}

// #Preview shows the view in Xcode's canvas without running the app.
#Preview {
    ContentView()
}
