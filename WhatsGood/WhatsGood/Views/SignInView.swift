import SwiftUI

/// Sign In / Sign Up with email and password (Supabase Auth).
/// On success, Supabase Auth emits a `.signedIn` event; AppState hears it
/// and RootView swaps to the main app — this view doesn't navigate itself.
struct SignInView: View {
    @Environment(AppState.self) private var appState

    // `@State` is private, view-owned storage. Each text field gets a
    // *binding* to one of these (`$email`), so typing updates the value and
    // the value updates the field.
    @State private var isSignUp = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    @State private var isWorking = false
    @State private var errorMessage: String?
    @State private var infoMessage: String?

    private var trimmedEmail: String { email.trimmingCharacters(in: .whitespaces) }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    /// Light validation so the button only enables with real-looking input.
    private var canSubmit: Bool {
        trimmedEmail.contains("@") && password.count >= 6
            && (!isSignUp || (1...40).contains(trimmedName.count))
            && !isWorking
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(Color.accentColor)
                    Text("What's Good?").font(.largeTitle.bold())
                    Text("Know what's good before you order.")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 40)

                Picker("Mode", selection: $isSignUp.animation()) {
                    Text("Sign In").tag(false)
                    Text("Sign Up").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: isSignUp) { errorMessage = nil; infoMessage = nil }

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
                        .onSubmit { if canSubmit { Task { await submit() } } }
                }

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let infoMessage {
                    Label(infoMessage, systemImage: "envelope.badge")
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    // A Button action is synchronous; `Task { }` starts an
                    // async context so we can `await` the network call.
                    Task { await submit() }
                } label: {
                    Group {
                        if isWorking {
                            ProgressView()
                        } else {
                            Text(isSignUp ? "Create Account" : "Sign In")
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canSubmit)
            }
            .padding(24)
            .frame(maxWidth: 440) // keeps the form readable on a wide iPad
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func submit() async {
        isWorking = true
        errorMessage = nil
        infoMessage = nil
        defer { isWorking = false }
        do {
            if isSignUp {
                let signedIn = try await appState.signUp(email: trimmedEmail, password: password,
                                                         displayName: trimmedName)
                if !signedIn {
                    infoMessage = "Check your email to confirm your account, then sign in."
                    isSignUp = false
                }
            } else {
                try await appState.signIn(email: trimmedEmail, password: password)
            }
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }
}

/// A `ViewModifier` bundles several modifiers so we can reuse them with one line.
struct FieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 10))
    }
}

#Preview {
    SignInView().environment(AppState(backend: nil))
}
