import Foundation
import Supabase

class ReactionService {
    static let shared = ReactionService()

    private let supabase = SupabaseManager.shared.client

    private init() {}

    // MARK: - Add Reaction
    func addReaction(
        photoId: UUID,
        emoji: String,
        reactorName: String?
    ) async throws -> Reaction {
        let deviceId = DeviceIdentifier.shared.id

        struct ReactionInsert: Encodable {
            let photo_id: UUID
            let emoji: String
            let reactor_name: String?
            let device_id: String
        }

        let insert = ReactionInsert(
            photo_id: photoId,
            emoji: emoji,
            reactor_name: reactorName,
            device_id: deviceId
        )

        let reaction: Reaction = try await supabase
            .from("reactions")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value

        return reaction
    }

    // MARK: - Remove Reaction
    func removeReaction(id: UUID) async throws {
        try await supabase
            .from("reactions")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    // MARK: - Remove Reaction by Emoji
    func removeReaction(photoId: UUID, emoji: String) async throws {
        let deviceId = DeviceIdentifier.shared.id

        try await supabase
            .from("reactions")
            .delete()
            .eq("photo_id", value: photoId.uuidString)
            .eq("emoji", value: emoji)
            .eq("device_id", value: deviceId)
            .execute()
    }

    // MARK: - Fetch Reactions
    func fetchReactions(photoId: UUID) async throws -> [Reaction] {
        let reactions: [Reaction] = try await supabase
            .from("reactions")
            .select()
            .eq("photo_id", value: photoId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value

        return reactions
    }

    // MARK: - Group Reactions by Emoji
    func groupReactions(_ reactions: [Reaction]) -> [String: Int] {
        var grouped: [String: Int] = [:]

        for reaction in reactions {
            grouped[reaction.emoji, default: 0] += 1
        }

        return grouped
    }

    // MARK: - Check if User Reacted
    func hasUserReacted(photoId: UUID, emoji: String) async throws -> Bool {
        let deviceId = DeviceIdentifier.shared.id

        let reactions: [Reaction] = try await supabase
            .from("reactions")
            .select()
            .eq("photo_id", value: photoId.uuidString)
            .eq("emoji", value: emoji)
            .eq("device_id", value: deviceId)
            .execute()
            .value

        return !reactions.isEmpty
    }

    // MARK: - Toggle Reaction
    func toggleReaction(photoId: UUID, emoji: String, reactorName: String?) async throws -> Bool {
        let hasReacted = try await hasUserReacted(photoId: photoId, emoji: emoji)

        if hasReacted {
            // Retirer la réaction
            try await removeReaction(photoId: photoId, emoji: emoji)
            return false
        } else {
            // Ajouter la réaction
            _ = try await addReaction(photoId: photoId, emoji: emoji, reactorName: reactorName)
            return true
        }
    }
}
