import SwiftUI

struct PhotoCard: View {
    let photo: Photo
    @State private var image: UIImage?
    @State private var isLoading = true

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 120, height: 120)
                    .clipped()
            } else if isLoading {
                Rectangle()
                    .fill(Color.bubbleCardBackground)
                    .frame(width: 120, height: 120)
                    .overlay {
                        ProgressView()
                    }
            } else {
                Rectangle()
                    .fill(Color.bubbleCardBackground)
                    .frame(width: 120, height: 120)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(Color.bubbleTextTertiary)
                    }
            }
        }
        .task {
            await loadImage()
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
