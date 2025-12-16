import SwiftUI

struct BubbleListView: View {
    @Environment(AuthViewModel.self) private var authViewModel
    @State private var viewModel = BubbleListViewModel()
    @State private var showCreateBubble = false

    var body: some View {
        NavigationStack {
            ZStack {
                if viewModel.isLoading && viewModel.bubbles.isEmpty {
                    ProgressView()
                } else if viewModel.bubbles.isEmpty {
                    // Empty state
                    VStack(spacing: 16) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.bubbleTextTertiary)

                        Text("Aucune bulle")
                            .font(.bubbleTitle2)
                            .foregroundStyle(Color.bubbleTextPrimary)

                        Text("Créez votre première bulle pour commencer à partager des photos")
                            .font(.bubbleBody)
                            .foregroundStyle(Color.bubbleTextSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 48)

                        Button {
                            showCreateBubble = true
                        } label: {
                            Label("Créer une bulle", systemImage: "plus")
                                .font(.bubbleHeadline)
                                .foregroundStyle(.white)
                                .padding()
                                .background(Color.bubbleAccent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .padding(.top, 16)
                    }
                } else {
                    // Liste des bulles et photos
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

                            // Section des bulles en carrousel
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Mes Bulles")
                                        .font(.bubbleTitle2)
                                        .foregroundStyle(Color.bubbleTextPrimary)

                                    Spacer()

                                    Button {
                                        showCreateBubble = true
                                    } label: {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(Color.bubbleAccent)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
                                        ForEach(viewModel.bubbles) { bubble in
                                            NavigationLink(value: bubble) {
                                                BubbleCard(bubble: bubble)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }

                            // Section des dernières photos
                            if !viewModel.recentPhotos.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Dernières photos")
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
            .sheet(isPresented: $showCreateBubble) {
                CreateBubbleView { newBubble in
                    viewModel.bubbles.insert(newBubble, at: 0)
                }
            }
        }
    }
}

#Preview {
    BubbleListView()
        .environment(AuthViewModel())
}
