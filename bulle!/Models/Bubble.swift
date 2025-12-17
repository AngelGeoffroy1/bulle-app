import Foundation

// MARK: - Bubble Model

/// Represents a photo-sharing bubble (group) in the application.
/// A bubble contains photos shared by its members and is owned by a creator.
struct Bubble: Identifiable, Codable, Hashable {
    
    /// Unique identifier for the bubble
    let id: UUID
    
    /// Display name of the bubble
    let name: String
    
    /// Optional description of the bubble
    let description: String?
    
    /// UUID of the user who created this bubble
    let creatorId: UUID
    
    /// Unique token used for sharing/joining the bubble
    let shareToken: String
    
    /// Date when the bubble was created
    let createdAt: Date
    
    /// Whether the bubble has been soft-deleted
    var isDeleted: Bool
    
    /// Storage path for the cover photo, if any
    let coverPhotoPath: String?

    // MARK: - Computed Properties
    
    /// URL for sharing/joining the bubble via deep link
    var shareURL: URL {
        URL(string: "bulle://join/\(shareToken)")!
    }

    /// Formatted text for sharing the bubble
    var shareText: String {
        "Rejoins ma Bulle! \(name) 🎉\n\(shareURL.absoluteString)"
    }

    // MARK: - Coding Keys
    
    enum CodingKeys: String, CodingKey {
        case id, name, description
        case creatorId = "creator_id"
        case shareToken = "share_token"
        case createdAt = "created_at"
        case isDeleted = "is_deleted"
        case coverPhotoPath = "cover_photo_path"
    }
}

