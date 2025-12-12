import Foundation
import Supabase

class BubbleService {
    static let shared = BubbleService()

    private let supabase = SupabaseManager.shared.client

    private init() {}

    // MARK: - Create Bubble
    func createBubble(name: String, description: String?) async throws -> Bubble {
        guard let creatorId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté pour créer une bulle"
            ])
        }

        struct BubbleInsert: Encodable {
            let name: String
            let description: String?
            let creator_id: UUID
        }

        let insert = BubbleInsert(
            name: name,
            description: description,
            creator_id: creatorId
        )

        let bubble: Bubble = try await supabase
            .from("bubbles")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value

        return bubble
    }

    // MARK: - Fetch User Bubbles
    func fetchUserBubbles() async throws -> [Bubble] {
        guard let userId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté"
            ])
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

    // MARK: - Fetch Bubble by ID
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

    // MARK: - Fetch Bubble by Share Token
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

    // MARK: - Delete Bubble
    func deleteBubble(id: UUID) async throws {
        guard let userId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté"
            ])
        }

        // Soft delete
        struct BubbleUpdate: Encodable {
            let is_deleted: Bool
        }

        try await supabase
            .from("bubbles")
            .update(BubbleUpdate(is_deleted: true))
            .eq("id", value: id.uuidString)
            .eq("creator_id", value: userId.uuidString)
            .execute()
    }

    // MARK: - Get Bubble Photo Count
    func getBubblePhotoCount(bubbleId: UUID) async throws -> Int {
        struct CountResult: Decodable {
            let count: Int
        }

        // Note: Supabase Swift ne supporte pas encore .count() directement
        // On va utiliser select avec count
        let photos: [Photo] = try await supabase
            .from("photos")
            .select()
            .eq("bubble_id", value: bubbleId.uuidString)
            .execute()
            .value

        return photos.count
    }

    // MARK: - Check if User is Creator
    func isCreator(of bubble: Bubble) async -> Bool {
        guard let userId = await AuthService.shared.currentUserID else {
            return false
        }
        return bubble.creatorId == userId
    }
}
