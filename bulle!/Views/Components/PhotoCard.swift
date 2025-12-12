import SwiftUI

struct PhotoCard: View {
    let photo: Photo
    @State private var image: UIImage?
    @State private var isLoading = true
    @State private var reactions: [Reaction] = []
    @State private var showReactionPicker = false
    @State private var reactorName = UserDefaults.standard.string(forKey: "com.bulle.userName") ?? ""

    var reactionCounts: [String: Int] {
        ReactionService.shared.groupReactions(reactions)
    }

    var totalReactions: Int {
        reactions.count
    }

    var body: some View {
        // Image avec réactions en overlay
        GeometryReader { geometry in
            ZStack(alignment: .bottomLeading) {
                // Image
                Group {
                    if let image = image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    } else if isLoading {
                        Rectangle()
                            .fill(Color.bubbleCardBackground)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .overlay {
                                ProgressView()
                            }
                    } else {
                        Rectangle()
                            .fill(Color.bubbleCardBackground)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .overlay {
                                Image(systemName: "photo")
                                    .foregroundStyle(Color.bubbleTextTertiary)
                            }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Réactions en overlay en bas
                if totalReactions > 0 {
                    HStack(spacing: 4) {
                        ForEach(Array(reactionCounts.keys.prefix(3)), id: \.self) { emoji in
                            Text(emoji)
                                .font(.caption)
                        }

                        Text("\(totalReactions)")
                            .font(.bubbleCaption)
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.6))
                    .clipShape(Capsule())
                    .padding(8)
                }
            }
            .onLongPressGesture(minimumDuration: 0.5) {
                print("👆 Long press sur photo: \(photo.id)")
                showReactionPicker = true
            }
        }
        .aspectRatio(3/4, contentMode: .fit)
        .task {
            await loadImage()
            await loadReactions()
        }
        .sheet(isPresented: $showReactionPicker) {
            ReactionPickerView(photo: photo, onReactionAdded: {
                Task {
                    await loadReactions()
                }
            })
            .presentationDetents([.height(120)])
            .presentationDragIndicator(.visible)
        }
    }

    private func loadImage() async {
        isLoading = true

        // Charger la thumbnail d'abord
        if let thumbnailPath = photo.thumbnailPath,
           let url = await PhotoService.shared.getThumbnailURL(thumbnailPath: thumbnailPath) {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let loadedImage = UIImage(data: data) {
                    await MainActor.run {
                        self.image = loadedImage
                    }
                }
            } catch {
                print("Error loading thumbnail: \(error)")
            }
        }

        isLoading = false
    }

    private func loadReactions() async {
        do {
            let fetchedReactions = try await ReactionService.shared.fetchReactions(photoId: photo.id)
            await MainActor.run {
                reactions = fetchedReactions
            }
        } catch {
            print("❌ Erreur chargement réactions: \(error)")
        }
    }
}

// Vue pour sélectionner une réaction
struct ReactionPickerView: View {
    let photo: Photo
    let onReactionAdded: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var reactorName = UserDefaults.standard.string(forKey: "com.bulle.userName") ?? ""

    var body: some View {
        VStack(spacing: 16) {
            Text("Ajouter une réaction")
                .font(.bubbleHeadline)
                .foregroundStyle(Color.bubbleTextPrimary)

            HStack(spacing: 20) {
                ForEach(ReactionEmoji.allCases, id: \.self) { reactionEmoji in
                    Button {
                        Task {
                            await addReaction(emoji: reactionEmoji.emoji)
                        }
                    } label: {
                        Text(reactionEmoji.emoji)
                            .font(.system(size: 40))
                    }
                }
            }
        }
        .padding()
    }

    private func addReaction(emoji: String) async {
        do {
            _ = try await ReactionService.shared.toggleReaction(
                photoId: photo.id,
                emoji: emoji,
                reactorName: reactorName.isEmpty ? nil : reactorName
            )
            print("✅ Réaction ajoutée: \(emoji)")
            onReactionAdded()
            await MainActor.run {
                dismiss()
            }
        } catch {
            print("❌ Erreur ajout réaction: \(error)")
        }
    }
}

#Preview {
    PhotoCard(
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
