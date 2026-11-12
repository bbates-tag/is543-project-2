import SwiftUI

// Screen 1: Sign In. Reads User (authenticate).
struct SignInView: View {
    @Binding var isSignedIn: Bool
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        // NavigationStack keeps a stack of screens and draws the back button.
        NavigationStack {
            Form {
                TextField("Email", text: $email)
                SecureField("Password", text: $password)

                // The braces after Button(...) are a "trailing closure": the function
                // to run on tap, written after the parentheses instead of inside them.
                Button("Sign In") {
                    isSignedIn = true   // placeholder: no real auth yet
                }

                // NavigationLink pushes its destination view onto the stack.
                NavigationLink("Create account") {
                    SignUpView(isSignedIn: $isSignedIn)
                }
            }
            .navigationTitle("Sign In")   // `.something()` calls are "modifiers": each returns a changed copy of the view
        }
    }
}

// Screen 2: Sign Up. Creates User + Profile.
struct SignUpView: View {
    @Binding var isSignedIn: Bool
    @State private var displayName = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        Form {
            TextField("Display name", text: $displayName)
            TextField("Email", text: $email)
            SecureField("Password", text: $password)

            Button("Sign Up") {
                isSignedIn = true   // placeholder
            }
        }
        .navigationTitle("Sign Up")
    }
}

#Preview {
    // .constant makes a fixed Binding, handy for previews.
    SignInView(isSignedIn: .constant(false))
}
