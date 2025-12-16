import Foundation

struct User: Identifiable, Codable, Hashable {
    let id: UUID
    let email: String
    let firstName: String
    let lastName: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, email
        case firstName = "first_name"
        case lastName = "last_name"
        case createdAt = "created_at"
    }
}
