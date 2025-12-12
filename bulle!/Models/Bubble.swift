import Foundation

struct Bubble: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let description: String?
    let creatorId: UUID
    let shareToken: String
    let createdAt: Date
    var isDeleted: Bool
    let coverPhotoPath: String?

    // Propriété calculée pour l'URL de partage
    var shareURL: URL {
        URL(string: "bulle://join/\(shareToken)")!
    }

    // Texte de partage formaté
    var shareText: String {
        "Rejoins ma Bulle! \(name) 🎉\n\(shareURL.absoluteString)"
    }

    enum CodingKeys: String, CodingKey {
        case id, name, description
        case creatorId = "creator_id"
        case shareToken = "share_token"
        case createdAt = "created_at"
        case isDeleted = "is_deleted"
        case coverPhotoPath = "cover_photo_path"
    }
}
