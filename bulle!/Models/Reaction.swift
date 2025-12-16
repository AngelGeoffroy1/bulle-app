import Foundation

struct Reaction: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let photoId: UUID
    let emoji: String
    let reactorName: String?
    let deviceId: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case photoId = "photo_id"
        case emoji
        case reactorName = "reactor_name"
        case deviceId = "device_id"
        case createdAt = "created_at"
    }
}

// Emojis prédéfinis pour les réactions
enum ReactionEmoji: String, CaseIterable {
    case heart = "❤️"
    case laughing = "😂"
    case heartEyes = "😍"
    case clap = "👏"
    case fire = "🔥"
    case party = "🎉"

    var emoji: String {
        return self.rawValue
    }
}
