import Foundation

struct BubbleMember: Identifiable, Codable, Hashable {
    let id: UUID
    let bubbleId: UUID
    let userId: UUID
    let joinedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case bubbleId = "bubble_id"
        case userId = "user_id"
        case joinedAt = "joined_at"
    }
}
