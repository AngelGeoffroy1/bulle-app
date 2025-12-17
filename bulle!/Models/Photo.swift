import Foundation

// MARK: - Photo Model

/// Represents a photo within a bubble.
/// Photos are stored in Supabase Storage and referenced by their paths.
struct Photo: Identifiable, Codable, Hashable, Sendable {
    
    /// Unique identifier for the photo
    let id: UUID
    
    /// UUID of the bubble this photo belongs to
    let bubbleId: UUID
    
    /// Storage path for the full-size photo
    let storagePath: String
    
    /// Storage path for the thumbnail image
    let thumbnailPath: String?
    
    /// Original filename of the uploaded photo
    let originalFilename: String?
    
    /// Name of the user who uploaded this photo
    let uploadedByName: String?
    
    /// Date when the photo was uploaded
    let createdAt: Date

    // MARK: - Coding Keys
    
    enum CodingKeys: String, CodingKey {
        case id
        case bubbleId = "bubble_id"
        case storagePath = "storage_path"
        case thumbnailPath = "thumbnail_path"
        case originalFilename = "original_filename"
        case uploadedByName = "uploaded_by_name"
        case createdAt = "created_at"
    }
}

// MARK: - URL Helpers

extension Photo {
    
    /// Gets the full-size image URL from storage.
    /// - Parameter storageService: The storage service to use for URL generation
    /// - Returns: The public URL for the image
    func imageURL(from storageService: StorageService) async -> URL? {
        return await storageService.getPublicURL(bucket: "bubble-photos", path: storagePath)
    }

    /// Gets the thumbnail image URL from storage.
    /// - Parameter storageService: The storage service to use for URL generation
    /// - Returns: The public URL for the thumbnail, or nil if no thumbnail exists
    func thumbnailURL(from storageService: StorageService) async -> URL? {
        guard let thumbnailPath = thumbnailPath else { return nil }
        return await storageService.getPublicURL(bucket: "bubble-thumbnails", path: thumbnailPath)
    }
}

