import Foundation
import SwiftUI
import PhotosUI

@Observable
class PhotoUploadViewModel {
    var selectedPhotos: [PhotosPickerItem] = []
    var loadedImages: [UIImage] = []
    var isUploading: Bool = false
    var uploadProgress: Double = 0.0
    var errorMessage: String?
    var successCount: Int = 0

    private let photoService = PhotoService.shared

    // MARK: - Load Images from Picker
    @MainActor
    func loadImages() async {
        loadedImages.removeAll()

        for item in selectedPhotos {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                loadedImages.append(image)
            }
        }
    }

    // MARK: - Upload Photos
    @MainActor
    func uploadPhotos(to bubbleId: UUID, uploaderName: String?) async {
        guard !loadedImages.isEmpty else { return }

        isUploading = true
        uploadProgress = 0.0
        successCount = 0
        errorMessage = nil

        let totalPhotos = Double(loadedImages.count)

        for (index, image) in loadedImages.enumerated() {
            do {
                _ = try await photoService.uploadPhoto(
                    image: image,
                    bubbleId: bubbleId,
                    uploaderName: uploaderName
                )
                successCount += 1
                print("✅ Photo \(index + 1)/\(loadedImages.count) uploadée")
            } catch {
                errorMessage = "Erreur lors de l'upload de certaines photos"
                print("❌ Error uploading photo \(index): \(error)")
            }

            uploadProgress = Double(index + 1) / totalPhotos
        }

        isUploading = false
        print("📊 Upload terminé: \(successCount)/\(loadedImages.count) photos uploadées")

        // Reset après un court délai
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 secondes
        reset()
    }

    // MARK: - Reset
    func reset() {
        selectedPhotos.removeAll()
        loadedImages.removeAll()
        uploadProgress = 0.0
        successCount = 0
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}
