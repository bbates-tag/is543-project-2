import SwiftUI

/// Sign In / Sign Up. There's no backend: tapping the button just flips
/// `appState.isSignedIn`, and RootView swaps to the main app.
struct SignInView: View {
    @Environment(AppState.self) private var appState

    // `@State` is private, view-owned storage. Each text field gets a
    // *binding* to one of these (`$email`), so typing updates the value and
    // the value updates the field.
    @State private var isSignUp = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    /// Very light validation so the button only enables with real-looking input.
    private var canSubmit: Bool {
        email.contains("@") && password.count >= 6 && (!isSignUp || !name.isEmpty)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(Color.accentColor)
                    Text("DishReview").font(.largeTitle.bold())
                    Text("Know what's good before you order.")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 40)

                Picker("Mode", selection: $isSignUp.animation()) {
                    Text("Sign In").tag(false)
                    Text("Sign Up").tag(true)
                }
                .pickerStyle(.segmented)

                VStack(spacing: 12) {
                    if isSignUp {
                        TextField("Display name", text: $name)
                            .textContentType(.name)
                            .modifier(FieldStyle())
                    }
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .modifier(FieldStyle())
                    SecureField("Password (6+ characters)", text: $password)
                        .textContentType(isSignUp ? .newPassword : .password)
                        .modifier(FieldStyle())
                }

                Button {
                    appState.signIn(email: email, displayName: isSignUp ? name : nil)
                } label: {
                    Text(isSignUp ? "Create Account" : "Sign In")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canSubmit)

                // Real "Sign in with Apple" needs a paid developer account
                // and a backend, so it's a disabled placeholder for now.
                Button {} label: {
                    Label("Sign in with Apple — coming soon", systemImage: "apple.logo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(true)

                Text("Prototype: any email and 6+ character password works. Nothing is sent anywhere.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: 440) // keeps the form readable on a wide iPad
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            isSignUp = appState.startOnSignUp
            // Pre-fill for screenshots / quick demos.
            if email.isEmpty { email = appState.currentUser?.email ?? "" }
            if isSignUp, name.isEmpty { name = appState.currentUser?.displayName ?? "" }
        }
    }
}

/// A `ViewModifier` bundles several modifiers so we can reuse them with one line.
private struct FieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 10))
    }
}

#Preview {
    SignInView().environment(AppState(isSignedIn: false))
}
