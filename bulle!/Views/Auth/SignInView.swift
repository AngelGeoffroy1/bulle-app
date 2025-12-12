import SwiftUI

struct SignInView: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var showSignUp = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                // Logo
                Image("logopng")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 120)
                    .padding(.bottom, 16)

                // Titre
                VStack(spacing: 8) {
                    Text("Bulle!")
                        .font(.bubbleLargeTitle)
                        .foregroundStyle(Color.bubbleAccent)

                    Text("Partagez vos moments")
                        .font(.bubbleBody)
                        .foregroundStyle(Color.bubbleTextSecondary)
                }
                .padding(.bottom, 32)

                // Formulaire
                VStack(spacing: 16) {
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
                        .textContentType(.password)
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

                // Bouton de connexion
                Button {
                    Task {
                        await authViewModel.signIn(email: email, password: password)
                    }
                } label: {
                    HStack {
                        if authViewModel.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Se connecter")
                                .font(.bubbleHeadline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.bubbleAccent)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty)
                .padding(.horizontal, 32)
                .padding(.top, 8)

                Spacer()

                // Inscription
                Button {
                    showSignUp = true
                } label: {
                    HStack(spacing: 4) {
                        Text("Pas encore de compte ?")
                            .foregroundStyle(Color.bubbleTextSecondary)
                        Text("S'inscrire")
                            .foregroundStyle(Color.bubbleAccent)
                            .fontWeight(.semibold)
                    }
                    .font(.bubbleCallout)
                }
                .padding(.bottom, 32)
            }
            .background(Color.bubbleBackground)
            .sheet(isPresented: $showSignUp) {
                SignUpView()
            }
        }
    }
}

#Preview {
    SignInView()
        .environment(AuthViewModel())
}
