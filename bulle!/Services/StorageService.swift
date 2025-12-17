import Foundation
import UIKit
import Supabase

// MARK: - Error Types

/// Errors that can occur during storage operations.
enum StorageServiceError: LocalizedError {
    case imageCompressionFailed
    case thumbnailCreationFailed
    
    var errorDescription: String? {
        switch self {
        case .imageCompressionFailed:
            return "Impossible de compresser l'image"
        case .thumbnailCreationFailed:
            return "Impossible de créer la miniature"
        }
    }
}

// MARK: - StorageService

/// Service responsible for file storage operations using Supabase Storage.
/// Handles image upload, download, compression, and thumbnail generation.
class StorageService {
    
    // MARK: - Singleton
    
    static let shared = StorageService()

    // MARK: - Properties
    
    private let supabase = SupabaseManager.shared.client

    // MARK: - Initialization
    
    private init() {}

    // MARK: - Image Compression
    
    /// Compresses an image to fit within a maximum size.
    /// - Parameters:
    ///   - image: The image to compress
    ///   - maxSizeMB: Maximum size in megabytes (default: from Constants)
    /// - Returns: Compressed JPEG data, or nil if compression fails
    func compressImage(_ image: UIImage, maxSizeMB: Double = Constants.Storage.maxPhotoSizeMB) -> Data? {
        var compression: CGFloat = 1.0
        var imageData = image.jpegData(compressionQuality: compression)

        // Reduce quality until we reach the max size
        while let data = imageData,
              Double(data.count) / 1_000_000 > maxSizeMB,
              compression > 0.1 {
            compression -= 0.1
            imageData = image.jpegData(compressionQuality: compression)
        }

        return imageData
    }

    // MARK: - Thumbnail Generation
    
    /// Creates a thumbnail from an image.
    /// - Parameters:
    ///   - image: The source image
    ///   - maxDimension: Maximum width or height of the thumbnail
    /// - Returns: The thumbnail image, or nil if creation fails
    func createThumbnail(
        _ image: UIImage,
        maxDimension: CGFloat = Constants.Storage.thumbnailMaxDimension
    ) -> UIImage? {
        let scale = maxDimension / max(image.size.width, image.size.height)

        // Image is already small enough
        guard scale < 1 else { return image }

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

    // MARK: - Upload
    
    /// Uploads image data to a storage bucket.
    /// - Parameters:
    ///   - data: The image data to upload
    ///   - bucket: The storage bucket name
    ///   - path: The file path within the bucket
    /// - Returns: The uploaded file path
    /// - Throws: Error if upload fails
    func uploadImage(
        _ data: Data,
        bucket: String,
        path: String
    ) async throws -> String {
        try await supabase.storage
            .from(bucket)
            .upload(
                path,
                data: data,
                options: FileOptions(
                    cacheControl: "3600",
                    contentType: "image/jpeg",
                    upsert: false
                )
            )

        return path
    }
    
    /// Uploads a photo with its thumbnail.
    /// - Parameters:
    ///   - image: The image to upload
    ///   - photoID: Unique identifier for the photo
    /// - Returns: Tuple containing the photo path and thumbnail path
    /// - Throws: `StorageServiceError` if compression or upload fails
    func uploadPhotoWithThumbnail(
        image: UIImage,
        photoID: UUID
    ) async throws -> (photoPath: String, thumbnailPath: String) {
        // Generate paths
        let photoPath = "\(photoID.uuidString).jpg"
        let thumbnailPath = "\(photoID.uuidString)_thumb.jpg"

        // Compress original image
        guard let photoData = compressImage(image) else {
            throw StorageServiceError.imageCompressionFailed
        }

        // Create thumbnail
        guard let thumbnail = createThumbnail(image),
              let thumbnailData = thumbnail.jpegData(compressionQuality: 0.8) else {
            throw StorageServiceError.thumbnailCreationFailed
        }

        // Upload thumbnail first (faster)
        _ = try await uploadImage(
            thumbnailData,
            bucket: Constants.Storage.thumbnailsBucket,
            path: thumbnailPath
        )

        // Upload full photo
        _ = try await uploadImage(
            photoData,
            bucket: Constants.Storage.photosBucket,
            path: photoPath
        )

        return (photoPath, thumbnailPath)
    }

    // MARK: - URL Generation
    
    /// Gets the public URL for a file in storage.
    /// - Parameters:
    ///   - bucket: The storage bucket name
    ///   - path: The file path within the bucket
    /// - Returns: The public URL, or nil if generation fails
    func getPublicURL(bucket: String, path: String) async -> URL? {
        do {
            let url = try supabase.storage
                .from(bucket)
                .getPublicURL(path: path)

            return url
        } catch {
            print("❌ Error getting public URL: \(error)")
            return nil
        }
    }

    // MARK: - Delete
    
    /// Deletes a file from storage.
    /// - Parameters:
    ///   - bucket: The storage bucket name
    ///   - path: The file path to delete
    /// - Throws: Error if deletion fails
    func deleteImage(bucket: String, path: String) async throws {
        try await supabase.storage
            .from(bucket)
            .remove(paths: [path])
    }

    // MARK: - Download
    
    /// Downloads a file from storage.
    /// - Parameters:
    ///   - bucket: The storage bucket name
    ///   - path: The file path to download
    /// - Returns: The file data
    /// - Throws: Error if download fails
    func downloadImage(bucket: String, path: String) async throws -> Data {
        return try await supabase.storage
            .from(bucket)
            .download(path: path)
    }
}

