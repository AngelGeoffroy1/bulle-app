import Foundation
import UIKit
import Supabase

class StorageService {
    static let shared = StorageService()

    private let supabase = SupabaseManager.shared.client

    private init() {}

    // MARK: - Image Compression
    func compressImage(_ image: UIImage, maxSizeMB: Double = Constants.Storage.maxPhotoSizeMB) -> Data? {
        var compression: CGFloat = 1.0
        var imageData = image.jpegData(compressionQuality: compression)

        // Réduire la qualité jusqu'à atteindre la taille max
        while let data = imageData,
              Double(data.count) / 1_000_000 > maxSizeMB,
              compression > 0.1 {
            compression -= 0.1
            imageData = image.jpegData(compressionQuality: compression)
        }

        return imageData
    }

    // MARK: - Create Thumbnail
    func createThumbnail(
        _ image: UIImage,
        maxDimension: CGFloat = Constants.Storage.thumbnailMaxDimension
    ) -> UIImage? {
        let scale = maxDimension / max(image.size.width, image.size.height)

        guard scale < 1 else { return image } // Image déjà assez petite

        let newSize = CGSize(
            width: image.size.width * scale,
            height: image.size.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: newSize)
        let thumbnail = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }

        return thumbnail
    }

    // MARK: - Upload Image
    func uploadImage(
        _ data: Data,
        bucket: String,
        path: String
    ) async throws -> String {
        let file = File(
            name: path,
            data: data,
            fileName: path,
            contentType: "image/jpeg"
        )

        try await supabase.storage
            .from(bucket)
            .upload(
                path: path,
                file: file,
                options: FileOptions(
                    cacheControl: "3600",
                    contentType: "image/jpeg",
                    upsert: false
                )
            )

        return path
    }

    // MARK: - Get Public URL
    func getPublicURL(bucket: String, path: String) async -> URL? {
        do {
            let urlString = try supabase.storage
                .from(bucket)
                .getPublicURL(path: path)

            return URL(string: urlString)
        } catch {
            print("Error getting public URL: \(error)")
            return nil
        }
    }

    // MARK: - Delete Image
    func deleteImage(bucket: String, path: String) async throws {
        try await supabase.storage
            .from(bucket)
            .remove(paths: [path])
    }

    // MARK: - Upload Photo with Thumbnail
    func uploadPhotoWithThumbnail(
        image: UIImage,
        photoID: UUID
    ) async throws -> (photoPath: String, thumbnailPath: String) {
        // Générer les chemins
        let photoPath = "\(photoID.uuidString).jpg"
        let thumbnailPath = "\(photoID.uuidString)_thumb.jpg"

        // Compresser l'image originale
        guard let photoData = compressImage(image) else {
            throw NSError(domain: "StorageService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Impossible de compresser l'image"
            ])
        }

        // Créer la thumbnail
        guard let thumbnail = createThumbnail(image),
              let thumbnailData = thumbnail.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "StorageService", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Impossible de créer la miniature"
            ])
        }

        // Upload thumbnail en premier (rapide)
        try await uploadImage(
            thumbnailData,
            bucket: Constants.Storage.thumbnailsBucket,
            path: thumbnailPath
        )

        // Upload photo complète
        try await uploadImage(
            photoData,
            bucket: Constants.Storage.photosBucket,
            path: photoPath
        )

        return (photoPath, thumbnailPath)
    }

    // MARK: - Download Image
    func downloadImage(bucket: String, path: String) async throws -> Data {
        return try await supabase.storage
            .from(bucket)
            .download(path: path)
    }
}
