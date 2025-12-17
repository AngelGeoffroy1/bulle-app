import Foundation
import UIKit
import Supabase

// MARK: - Error Types

/// Errors that can occur during bubble operations.
enum BubbleServiceError: LocalizedError {
    case notAuthenticated
    case bubbleNotFound
    case imageCompressionFailed
    case unknown(String)
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Vous devez être connecté"
        case .bubbleNotFound:
            return "Bulle introuvable"
        case .imageCompressionFailed:
            return "Impossible de compresser l'image de couverture"
        case .unknown(let message):
            return message
        }
    }
}

// MARK: - Encodable Types

/// Insert payload for creating a new bubble.
private struct BubbleInsert: Encodable {
    let name: String
    let description: String?
    let creator_id: UUID
    let cover_photo_path: String?
}

/// Update payload for modifying bubble with cover.
private struct BubbleUpdateWithCover: Encodable {
    let name: String
    let description: String?
    let cover_photo_path: String?
}

/// Update payload for modifying bubble without cover.
private struct BubbleUpdateSimple: Encodable {
    let name: String
    let description: String?
}

/// Update payload for soft delete.
private struct BubbleSoftDelete: Encodable {
    let is_deleted: Bool
}

/// Insert payload for bubble membership.
private struct MemberInsert: Encodable {
    let bubble_id: UUID
    let user_id: UUID
}

// MARK: - BubbleService

/// Service responsible for bubble CRUD operations and membership management.
class BubbleService {
    
    // MARK: - Singleton
    
    static let shared = BubbleService()

    // MARK: - Properties
    
    private let supabase = SupabaseManager.shared.client
    private let storageService = StorageService.shared

    // MARK: - Initialization
    
    private init() {}

    // MARK: - Create
    
    /// Creates a new bubble with optional cover image.
    /// - Parameters:
    ///   - name: Name of the bubble
    ///   - description: Optional description
    ///   - coverImage: Optional cover image
    /// - Returns: The created Bubble
    /// - Throws: `BubbleServiceError` if creation fails
    func createBubble(name: String, description: String?, coverImage: UIImage? = nil) async throws -> Bubble {
        guard let creatorId = await AuthService.shared.currentUserID else {
            print("❌ Pas d'utilisateur connecté")
            throw BubbleServiceError.notAuthenticated
        }

        print("✅ Utilisateur connecté: \(creatorId)")

        // Upload cover image if present
        let coverPhotoPath = try await uploadCoverImageIfNeeded(coverImage)

        let insert = BubbleInsert(
            name: name,
            description: description,
            creator_id: creatorId,
            cover_photo_path: coverPhotoPath
        )

        print("📤 Envoi de la bulle: \(name)")

        do {
            let bubble: Bubble = try await supabase
                .from("bubbles")
                .insert(insert)
                .select()
                .single()
                .execute()
                .value

            print("✅ Bulle créée avec succès: \(bubble.id)")
            return bubble
        } catch {
            print("❌ Erreur lors de la création de la bulle: \(error)")
            throw error
        }
    }

    // MARK: - Read
    
    /// Fetches all bubbles created by the current user.
    /// - Returns: Array of bubbles owned by the user
    /// - Throws: `BubbleServiceError` if not authenticated
    func fetchUserBubbles() async throws -> [Bubble] {
        guard let userId = await AuthService.shared.currentUserID else {
            throw BubbleServiceError.notAuthenticated
        }

        let bubbles: [Bubble] = try await supabase
            .from("bubbles")
            .select()
            .eq("creator_id", value: userId.uuidString)
            .eq("is_deleted", value: false)
            .order("created_at", ascending: false)
            .execute()
            .value

        return bubbles
    }

    /// Fetches a bubble by its ID.
    /// - Parameter id: The bubble's UUID
    /// - Returns: The bubble, or nil if not found
    func fetchBubble(byId id: UUID) async throws -> Bubble? {
        let bubble: Bubble = try await supabase
            .from("bubbles")
            .select()
            .eq("id", value: id.uuidString)
            .eq("is_deleted", value: false)
            .single()
            .execute()
            .value

        return bubble
    }

    /// Fetches a bubble by its share token.
    /// - Parameter token: The bubble's share token
    /// - Returns: The bubble, or nil if not found
    func fetchBubble(byShareToken token: String) async throws -> Bubble? {
        let bubble: Bubble = try await supabase
            .from("bubbles")
            .select()
            .eq("share_token", value: token)
            .eq("is_deleted", value: false)
            .single()
            .execute()
            .value

        return bubble
    }

    /// Gets the photo count for a bubble.
    /// - Parameter bubbleId: The bubble's UUID
    /// - Returns: Number of photos in the bubble
    func getBubblePhotoCount(bubbleId: UUID) async throws -> Int {
        let photos: [Photo] = try await supabase
            .from("photos")
            .select()
            .eq("bubble_id", value: bubbleId.uuidString)
            .execute()
            .value

        return photos.count
    }

    // MARK: - Update
    
    /// Updates a bubble's details.
    /// - Parameters:
    ///   - id: The bubble's UUID
    ///   - name: New name
    ///   - description: New description
    ///   - coverImage: New cover image (optional)
    ///   - updateCover: Whether to update the cover image
    /// - Returns: The updated Bubble
    /// - Throws: `BubbleServiceError` if update fails
    func updateBubble(id: UUID, name: String, description: String?, coverImage: UIImage? = nil, updateCover: Bool = false) async throws -> Bubble {
        guard let userId = await AuthService.shared.currentUserID else {
            throw BubbleServiceError.notAuthenticated
        }

        print("✅ Modification de la bulle: \(id)")

        do {
            let bubble: Bubble
            
            if updateCover {
                let coverPhotoPath = try await uploadCoverImageIfNeeded(coverImage)
                print("🔍 Mise à jour avec modification de la cover")
                
                let update = BubbleUpdateWithCover(
                    name: name,
                    description: description,
                    cover_photo_path: coverPhotoPath
                )

                bubble = try await supabase
                    .from("bubbles")
                    .update(update)
                    .eq("id", value: id.uuidString)
                    .eq("creator_id", value: userId.uuidString)
                    .select()
                    .single()
                    .execute()
                    .value
            } else {
                print("🔍 Mise à jour sans modification de la cover")
                
                let update = BubbleUpdateSimple(name: name, description: description)

                bubble = try await supabase
                    .from("bubbles")
                    .update(update)
                    .eq("id", value: id.uuidString)
                    .eq("creator_id", value: userId.uuidString)
                    .select()
                    .single()
                    .execute()
                    .value
            }

            print("✅ Bulle modifiée avec succès: \(bubble.id)")
            return bubble
        } catch {
            print("❌ Erreur lors de la modification de la bulle: \(error)")
            throw error
        }
    }

    // MARK: - Delete
    
    /// Soft deletes a bubble (marks as deleted without removing data).
    /// - Parameter id: The bubble's UUID to delete
    /// - Throws: Error if deletion fails
    func deleteBubble(id: UUID) async throws {
        guard let userId = await AuthService.shared.currentUserID else {
            throw BubbleServiceError.notAuthenticated
        }

        try await supabase
            .from("bubbles")
            .update(BubbleSoftDelete(is_deleted: true))
            .eq("id", value: id.uuidString)
            .eq("creator_id", value: userId.uuidString)
            .execute()
    }

    // MARK: - Ownership
    
    /// Checks if the current user is the creator of a bubble.
    /// - Parameter bubble: The bubble to check
    /// - Returns: True if the current user created this bubble
    func isCreator(of bubble: Bubble) async -> Bool {
        guard let userId = await AuthService.shared.currentUserID else {
            return false
        }
        return bubble.creatorId == userId
    }

    // MARK: - Membership
    
    /// Fetches bubbles where the user is a member (not the creator).
    /// - Returns: Array of shared bubbles
    /// - Throws: `BubbleServiceError` if not authenticated
    func fetchSharedBubbles() async throws -> [Bubble] {
        guard let userId = await AuthService.shared.currentUserID else {
            throw BubbleServiceError.notAuthenticated
        }

        // Get the bubble IDs the user is a member of
        let memberships: [BubbleMember] = try await supabase
            .from("bubble_members")
            .select()
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value

        guard !memberships.isEmpty else {
            return []
        }

        // Fetch those bubbles
        let bubbleIds = memberships.map { $0.bubbleId.uuidString }
        let bubbles: [Bubble] = try await supabase
            .from("bubbles")
            .select()
            .in("id", values: bubbleIds)
            .eq("is_deleted", value: false)
            .order("created_at", ascending: false)
            .execute()
            .value

        return bubbles
    }

    /// Joins a bubble as a member.
    /// - Parameter bubbleId: The bubble's UUID to join
    /// - Throws: Error if joining fails
    func joinBubble(bubbleId: UUID) async throws {
        guard let userId = await AuthService.shared.currentUserID else {
            throw BubbleServiceError.notAuthenticated
        }

        let insert = MemberInsert(bubble_id: bubbleId, user_id: userId)

        try await supabase
            .from("bubble_members")
            .insert(insert)
            .execute()

        print("✅ Rejoint la bulle: \(bubbleId)")
    }

    /// Leaves a bubble (removes membership).
    /// - Parameter bubbleId: The bubble's UUID to leave
    /// - Throws: Error if leaving fails
    func leaveBubble(bubbleId: UUID) async throws {
        guard let userId = await AuthService.shared.currentUserID else {
            throw BubbleServiceError.notAuthenticated
        }

        try await supabase
            .from("bubble_members")
            .delete()
            .eq("bubble_id", value: bubbleId.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()

        print("✅ Quitté la bulle: \(bubbleId)")
    }

    /// Checks if the current user is a member of a bubble.
    /// - Parameter bubble: The bubble to check
    /// - Returns: True if the user is a member
    func isMember(of bubble: Bubble) async -> Bool {
        guard let userId = await AuthService.shared.currentUserID else {
            return false
        }

        do {
            let members: [BubbleMember] = try await supabase
                .from("bubble_members")
                .select()
                .eq("bubble_id", value: bubble.id.uuidString)
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value

            return !members.isEmpty
        } catch {
            return false
        }
    }
    
    // MARK: - Private Helpers
    
    /// Uploads a cover image if provided and returns the storage path.
    /// - Parameter coverImage: Optional image to upload
    /// - Returns: The storage path, or nil if no image
    /// - Throws: `BubbleServiceError.imageCompressionFailed` if compression fails
    private func uploadCoverImageIfNeeded(_ coverImage: UIImage?) async throws -> String? {
        guard let coverImage = coverImage else {
            return nil
        }
        
        print("📸 Upload de la photo de couverture...")
        let coverID = UUID()
        let path = "covers/\(coverID.uuidString).jpg"

        guard let imageData = storageService.compressImage(coverImage, maxSizeMB: 5.0) else {
            throw BubbleServiceError.imageCompressionFailed
        }

        let uploadedPath = try await storageService.uploadImage(
            imageData,
            bucket: Constants.Storage.coversBucket,
            path: path
        )
        print("✅ Photo de couverture uploadée: \(uploadedPath)")
        
        return uploadedPath
    }
}

