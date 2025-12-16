import SwiftUI

struct SignUpView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AuthViewModel.self) private var authViewModel

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                // Logo
                Image("logopng")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 100)
                    .padding(.bottom, 16)

                // Titre
                VStack(spacing: 8) {
                    Text("Créer un compte")
                        .font(.bubbleTitle)
                        .foregroundStyle(Color.bubbleTextPrimary)

                    Text("Rejoignez Bulle! et partagez")
                        .font(.bubbleBody)
                        .foregroundStyle(Color.bubbleTextSecondary)
                }
                .padding(.bottom, 32)

                // Formulaire
                VStack(spacing: 16) {
                    // Prénom et Nom
                    HStack(spacing: 12) {
                        TextField("Prénom", text: $firstName)
                            .textContentType(.givenName)
                            .autocorrectionDisabled()
                            .padding()
                            .background(Color.bubbleCardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .font(.bubbleBody)

                        TextField("Nom", text: $lastName)
                            .textContentType(.familyName)
                            .autocorrectionDisabled()
                            .padding()
                            .background(Color.bubbleCardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .font(.bubbleBody)
                    }

                    // Email
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding()
                        .background(Color.bubbleCardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .font(.bubbleBody)

                    // Mot de passe
                    SecureField("Mot de passe", text: $password)
                        .textContentType(.newPassword)
                        .padding()
                        .background(Color.bubbleCardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .font(.bubbleBody)

                    // Confirmation mot de passe
                    SecureField("Confirmer le mot de passe", text: $confirmPassword)
                        .textContentType(.newPassword)
                        .padding()
                        .background(Color.bubbleCardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .font(.bubbleBody)
                }
                .padding(.horizontal, 32)

                // Message d'erreur
                if let error = authViewModel.errorMessage {
                    Text(error)
                        .font(.bubbleFootnote)
                        .foregroundStyle(Color.bubbleError)
                        .padding(.horizontal, 32)
                        .multilineTextAlignment(.center)
                }

                // Bouton d'inscription
                Button {
                    Task {
                        await authViewModel.signUp(
                            firstName: firstName,
                            lastName: lastName,
                            email: email,
                            password: password,
                            confirmPassword: confirmPassword
                        )
                        if authViewModel.isAuthenticated {
                            dismiss()
                        }
                    }
                } label: {
                    HStack {
                        if authViewModel.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("S'inscrire")
                                .font(.bubbleHeadline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.bubbleAccent)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(authViewModel.isLoading || firstName.isEmpty || lastName.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty)
                .padding(.horizontal, 32)
                .padding(.top, 8)

                Spacer()
            }
            .background(Color.bubbleBackground)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        dismiss()
                    }
                    .font(.bubbleBody)
                    .foregroundStyle(Color.bubbleAccent)
                }
            }
        }
    }
}

#Preview {
    SignUpView()
        .environment(AuthViewModel())
}
