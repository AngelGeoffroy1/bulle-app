import SwiftUI

struct SharedBubblesView: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @State private var viewModel = SharedBubblesViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                if viewModel.isLoading && viewModel.bubbles.isEmpty {
                    ProgressView()
                } else if viewModel.bubbles.isEmpty {
                    // Empty state
                    ScrollView {
                        VStack(spacing: 16) {
                            Image(systemName: "person.2.slash")
                                .font(.system(size: 60))
                                .foregroundStyle(Color.bubbleTextTertiary)

                            Text("Aucune bulle partagée")
                                .font(.bubbleTitle2)
                                .foregroundStyle(Color.bubbleTextPrimary)

                            Text("Rejoignez une bulle via un lien de partage pour la voir apparaître ici")
                                .font(.bubbleBody)
                                .foregroundStyle(Color.bubbleTextSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 48)
                        }
                        .frame(maxWidth: .infinity, minHeight: 400)
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }
                } else {
                    // Liste des bulles et photos en carrousel
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            // Logo + Typewriter
                            HStack(alignment: .bottom, spacing: 12) {
                                Image("logopng")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 70)
                                
                                TypewriterText(words: ["Souvenirs", "Moments", "Partages", "Émotions"])
                                
                                Spacer()
                            }
                            .padding(.horizontal)

                            // Section des bulles partagées en carrousel
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Bulles partagées")
                                    .font(.bubbleTitle2)
                                    .foregroundStyle(Color.bubbleTextPrimary)
                                    .padding(.horizontal)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
                                        ForEach(viewModel.bubbles) { bubble in
                                            NavigationLink(value: bubble) {
                                                BubbleCard(bubble: bubble)
                                            }
                                            .buttonStyle(.plain)
                                            .contextMenu {
                                                Button(role: .destructive) {
                                                    Task {
                                                        await viewModel.leaveBubble(bubble)
                                                    }
                                                } label: {
                                                    Label("Quitter", systemImage: "rectangle.portrait.and.arrow.right")
                                                }
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }

                            // Section des derniers partages
                            if !viewModel.recentPhotos.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Derniers partages")

                                        .font(.bubbleTitle2)
                                        .foregroundStyle(Color.bubbleTextPrimary)
                                        .padding(.horizontal)

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        LazyHStack(spacing: 12) {
                                            ForEach(viewModel.recentPhotos) { photo in
                                                RecentPhotoCard(photo: photo)
                                            }
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                        .padding(.vertical)
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarHidden(true)
            .navigationDestination(for: Bubble.self) { bubble in
                BubbleDetailView(bubbleId: bubble.id)
            }
            .onReceive(NotificationCenter.default.publisher(for: .bubbleJoined)) { _ in
                // Rafraîchir la liste quand une bulle est rejointe
                Task {
                    await viewModel.refresh()
                }
            }
        }
    }
}

#Preview {
    SharedBubblesView()
        .environment(AuthViewModel())
}
