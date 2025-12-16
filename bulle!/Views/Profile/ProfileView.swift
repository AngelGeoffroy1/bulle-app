import SwiftUI

struct ProfileView: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @State private var viewModel = ProfileViewModel()
    @State private var showLogoutConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                // Section Profil
                Section {
                    HStack(spacing: 16) {
                        // Avatar
                        ZStack {
                            Circle()
                                .fill(Color.bubbleAccent.opacity(0.2))
                                .frame(width: 70, height: 70)

                            Text(avatarInitial)
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(Color.bubbleAccent)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(viewModel.user?.email ?? "Chargement...")
                                .font(.bubbleHeadline)
                                .foregroundStyle(Color.bubbleTextPrimary)

                            Text("Membre depuis le \(viewModel.formattedJoinDate)")
                                .font(.bubbleCaption)
                                .foregroundStyle(Color.bubbleTextSecondary)
                        }
                    }
                    .padding(.vertical, 8)
                }

                // Section Statistiques (placeholder pour plus tard)
                Section("Statistiques") {
                    HStack {
                        Label("Email", systemImage: "envelope.fill")
                            .foregroundStyle(Color.bubbleTextSecondary)
                        Spacer()
                        Text(viewModel.user?.email ?? "-")
                            .foregroundStyle(Color.bubbleTextPrimary)
                    }
                }

                // Section Déconnexion
                Section {
                    Button(role: .destructive) {
                        showLogoutConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Label("Déconnexion", systemImage: "rectangle.portrait.and.arrow.right")
                                .font(.bubbleHeadline)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.large)
            .refreshable {
                await viewModel.refresh()
            }
            .confirmationDialog(
                "Déconnexion",
                isPresented: $showLogoutConfirmation,
                titleVisibility: .visible
            ) {
                Button("Déconnexion", role: .destructive) {
                    Task {
                        await authViewModel.signOut()
                    }
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Êtes-vous sûr de vouloir vous déconnecter ?")
            }
        }
    }

    private var avatarInitial: String {
        guard let email = viewModel.user?.email,
              let firstChar = email.first else {
            return "?"
        }
        return String(firstChar).uppercased()
    }
}

#Preview {
    ProfileView()
        .environment(AuthViewModel())
}
