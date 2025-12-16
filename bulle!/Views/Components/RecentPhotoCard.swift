import SwiftUI

struct RecentPhotoCard: View {
    let photo: Photo
    @State private var photoImage: UIImage?
    @State private var isLoading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Image de la photo
            Group {
                if let photoImage = photoImage {
                    Image(uiImage: photoImage)
                        .resizable()
                        .scaledToFill()
                } else if isLoading {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.bubbleCardBackground)
                        .overlay {
                            ProgressView()
                        }
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.2))
                        .overlay {
                            Image(systemName: "photo")
                                .font(.system(size: 30))
                                .foregroundStyle(.gray)
                        }
                }
            }
            .frame(width: 150, height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            // Nom de l'uploader
            if let uploaderName = photo.uploadedByName {
                Text(uploaderName)
                    .font(.bubbleCaption)
                    .foregroundStyle(Color.bubbleTextSecondary)
                    .lineLimit(1)
            }

            // Date
            Text(photo.createdAt, style: .relative)
                .font(.bubbleCaption)
                .foregroundStyle(Color.bubbleTextTertiary)
        }
        .frame(width: 150)
        .task {
            await loadPhoto()
        }
    }

    private func loadPhoto() async {
        isLoading = true

        // Essayer de charger la thumbnail d'abord, sinon la photo complète
        let loadedImage: UIImage?
        if let thumbnailPath = photo.thumbnailPath {
            loadedImage = await ImageCacheService.shared.loadThumbnail(path: thumbnailPath)
        } else {
            loadedImage = await ImageCacheService.shared.loadFullPhoto(path: photo.storagePath)
        }

        if let loadedImage = loadedImage {
            await MainActor.run {
                self.photoImage = loadedImage
            }
        }

        isLoading = false
    }
}

#Preview {
    RecentPhotoCard(
        photo: Photo(
            id: UUID(),
            bubbleId: UUID(),
            storagePath: "test.jpg",
            thumbnailPath: nil,
            originalFilename: "test.jpg",
            uploadedByName: "Sophie",
            createdAt: Date()
        )
    )
    .padding()
}
