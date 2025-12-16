import Foundation

struct Comment: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let photoId: UUID
    let authorName: String
    let content: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case photoId = "photo_id"
        case authorName = "author_name"
        case content
        case createdAt = "created_at"
    }
}

extension Comment {
    // Temps relatif pour l'affichage
    var relativeTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }

    // Initiales de l'auteur pour l'avatar
    var authorInitials: String {
        let components = authorName.split(separator: " ")
        if components.count >= 2 {
            let first = components[0].prefix(1).uppercased()
            let last = components[1].prefix(1).uppercased()
            return "\(first)\(last)"
        } else if let first = components.first {
            return String(first.prefix(2).uppercased())
        }
        return "?"
    }
}
