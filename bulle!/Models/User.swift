import Foundation

// MARK: - User Model

/// Represents a user account in the application.
struct User: Identifiable, Codable, Hashable {
    
    /// Unique identifier matching Supabase Auth user ID
    let id: UUID
    
    /// User's email address
    let email: String
    
    /// User's first name
    let firstName: String
    
    /// User's last name
    let lastName: String
    
    /// Date when the account was created
    let createdAt: Date

    // MARK: - Computed Properties
    
    /// Full display name combining first and last name
    var fullName: String {
        "\(firstName) \(lastName)"
    }

    // MARK: - Coding Keys
    
    enum CodingKeys: String, CodingKey {
        case id, email
        case firstName = "first_name"
        case lastName = "last_name"
        case createdAt = "created_at"
    }
}

