import SwiftUI

struct PhotoDetailView: View {
    let photo: Photo
    @State private var viewModel: PhotoDetailViewModel
    @State private var image: UIImage?
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var showComments = false

    init(photo: Photo) {
        self.photo = photo
        _viewModel = State(initialValue: PhotoDetailViewModel(photo: photo))
    }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Image principale
                if let image = image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(scale)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { value in
                                    scale = lastScale * value
                                }
                                .onEnded { _ in
                                    lastScale = scale
                                    // Reset si trop petit
                                    if scale < 1 {
                                        withAnimation(.spring(response: 0.3)) {
                                            scale = 1
                                            lastScale = 1
                                        }
                                    }
                                    // Limiter le zoom
                                    if scale > 5 {
                                        withAnimation(.spring(response: 0.3)) {
                                            scale = 5
                                            lastScale = 5
                                        }
                                    }
                                }
                        )
                        .gesture(
                            TapGesture(count: 2)
                                .onEnded {
                                    withAnimation(.spring(response: 0.3)) {
                                        if scale > 1 {
                                            scale = 1
                                            lastScale = 1
                                        } else {
                                            scale = 2
                                            lastScale = 2
                                        }
                                    }
                                }
                        )
                } else {
                    ProgressView()
                        .tint(.white)
                }

                // Barre de réactions et commentaires
                HStack(spacing: 24) {
                    // Réactions
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(ReactionEmoji.allCases, id: \.self) { reactionEmoji in
                                ReactionButton(
                                    emoji: reactionEmoji.emoji,
                                    count: viewModel.groupedReactions[reactionEmoji.emoji] ?? 0,
                                    isSelected: viewModel.hasUserReacted(emoji: reactionEmoji.emoji)
                                ) {
                                    Task {
                                        await viewModel.toggleReaction(
                                            emoji: reactionEmoji.emoji,
                                            reactorName: UserDefaults.standard.string(forKey: "com.bulle.userName")
                                        )
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    // Bouton commentaires
                    Button {
                        showComments = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "bubble.left")
                            if !viewModel.comments.isEmpty {
                                Text("\(viewModel.comments.count)")
                                    .font(.bubbleFootnote)
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Capsule())
                    }
                    .padding(.trailing)
                }
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.8))
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(isPresented: $showComments) {
            ReactionPickerView(photo: photo) {
                Task {
                    await viewModel.loadCommentsAndReactions()
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task {
            await loadFullImage()
        }
        .onDisappear {
            viewModel.cleanup()
        }
    }

    private func loadFullImage() async {
        if let url = await PhotoService.shared.getPhotoURL(storagePath: photo.storagePath) {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let loadedImage = UIImage(data: data) {
                    await MainActor.run {
                        self.image = loadedImage
                    }
                }
            } catch {
                print("Error loading full image: \(error)")
            }
        }
    }
}

// Bouton de réaction
struct ReactionButton: View {
    let emoji: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(emoji)
                    .font(.title3)
                if count > 0 {
                    Text("\(count)")
                        .font(.bubbleFootnote)
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                isSelected
                    ? Color.bubbleAccent
                    : Color.white.opacity(0.2)
            )
            .clipShape(Capsule())
        }
        .scaleEffect(isSelected ? 1.1 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
    }
}

#Preview {
    NavigationStack {
        PhotoDetailView(
            photo: Photo(
                id: UUID(),
                bubbleId: UUID(),
                storagePath: "test.jpg",
                thumbnailPath: "test_thumb.jpg",
                originalFilename: "test.jpg",
                uploadedByName: "Test User",
                createdAt: Date()
            )
        )
    }
}
