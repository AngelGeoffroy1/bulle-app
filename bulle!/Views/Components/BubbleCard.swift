import SwiftUI

struct BubbleCard: View {
    let bubble: Bubble
    @State private var coverImage: UIImage?
    @State private var isLoadingCover = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Image de couverture ou placeholder
            Group {
                if let coverImage = coverImage {
                    Image(uiImage: coverImage)
                        .resizable()
                        .scaledToFill()
                } else if isLoadingCover {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.bubbleCardBackground)
                        .overlay {
                            ProgressView()
                        }
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.bubbleAccent.opacity(0.6),
                                    Color.bubbleAccent.opacity(0.3)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay {
                            Image(systemName: "photo.stack")
                                .font(.system(size: 40))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // Nom de la bulle
            Text(bubble.name)
                .font(.bubbleHeadline)
                .foregroundStyle(Color.bubbleTextPrimary)
                .lineLimit(2)

            // Description (si présente)
            if let description = bubble.description, !description.isEmpty {
                Text(description)
                    .font(.bubbleFootnote)
                    .foregroundStyle(Color.bubbleTextSecondary)
                    .lineLimit(2)
            }

            // Date de création
            Text(bubble.createdAt, style: .relative)
                .font(.bubbleCaption)
                .foregroundStyle(Color.bubbleTextTertiary)
        }
        .padding()
        .background(Color.bubbleCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
        .task {
            await loadCoverImage()
        }
    }

    private func loadCoverImage() async {
        guard let coverPhotoPath = bubble.coverPhotoPath else { return }

        isLoadingCover = true

        if let url = await StorageService.shared.getPublicURL(
            bucket: Constants.Storage.coversBucket,
            path: coverPhotoPath
        ) {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let loadedImage = UIImage(data: data) {
                    await MainActor.run {
                        self.coverImage = loadedImage
                    }
                }
            } catch {
                print("❌ Error loading cover image: \(error)")
            }
        }

        isLoadingCover = false
    }
}

#Preview {
    BubbleCard(
        bubble: Bubble(
            id: UUID(),
            name: "Mariage Sophie & Thomas",
            description: "Photos du grand jour",
            creatorId: UUID(),
            shareToken: "abc123",
            createdAt: Date(),
            isDeleted: false,
            coverPhotoPath: nil
        )
    )
    .padding()
}
