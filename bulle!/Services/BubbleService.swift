import Foundation
import UIKit
import Supabase

class BubbleService {
    static let shared = BubbleService()

    private let supabase = SupabaseManager.shared.client
    private let storageService = StorageService.shared

    private init() {}

    // MARK: - Create Bubble
    func createBubble(name: String, description: String?, coverImage: UIImage? = nil) async throws -> Bubble {
        guard let creatorId = await AuthService.shared.currentUserID else {
            print("❌ Pas d'utilisateur connecté")
            throw NSError(domain: "BubbleService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté pour créer une bulle"
            ])
        }

        print("✅ Utilisateur connecté: \(creatorId)")

        // Upload de la photo de couverture si présente
        var coverPhotoPath: String? = nil
        if let coverImage = coverImage {
            print("📸 Upload de la photo de couverture...")
            let coverID = UUID()
            let path = "covers/\(coverID.uuidString).jpg"

            guard let imageData = storageService.compressImage(coverImage, maxSizeMB: 5.0) else {
                throw NSError(domain: "BubbleService", code: 4, userInfo: [
                    NSLocalizedDescriptionKey: "Impossible de compresser l'image de couverture"
                ])
            }

            coverPhotoPath = try await storageService.uploadImage(
                imageData,
                bucket: Constants.Storage.coversBucket,
                path: path
            )
            print("✅ Photo de couverture uploadée: \(coverPhotoPath!)")
        }

        struct BubbleInsert: Encodable {
            let name: String
            let description: String?
            let creator_id: UUID
            let cover_photo_path: String?
        }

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

    // MARK: - Update Bubble
    func updateBubble(id: UUID, name: String, description: String?, coverImage: UIImage? = nil, updateCover: Bool = false) async throws -> Bubble {
        guard let userId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 5, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté"
            ])
        }

        print("✅ Modification de la bulle: \(id)")

        // Upload de la nouvelle photo de couverture si changée
        var coverPhotoPath: String? = nil
        if updateCover {
            if let coverImage = coverImage {
                print("📸 Upload de la nouvelle photo de couverture...")
                let coverID = UUID()
                let path = "covers/\(coverID.uuidString).jpg"

                guard let imageData = storageService.compressImage(coverImage, maxSizeMB: 5.0) else {
                    throw NSError(domain: "BubbleService", code: 6, userInfo: [
                        NSLocalizedDescriptionKey: "Impossible de compresser l'image de couverture"
                    ])
                }

                coverPhotoPath = try await storageService.uploadImage(
                    imageData,
                    bucket: Constants.Storage.coversBucket,
                    path: path
                )
                print("✅ Nouvelle photo de couverture uploadée: \(coverPhotoPath!)")
            } else {
                // L'utilisateur a supprimé la photo de couverture
                coverPhotoPath = nil
                print("🗑️ Photo de couverture supprimée")
            }
        }

        print("📤 Envoi de la modification...")

        do {
            let bubble: Bubble

            // Utiliser différentes structures selon si on met à jour la cover ou non
            if updateCover {
                struct BubbleUpdateWithCover: Encodable {
                    let name: String
                    let description: String?
                    let cover_photo_path: String?
                }

                let update = BubbleUpdateWithCover(
                    name: name,
                    description: description,
                    cover_photo_path: coverPhotoPath
                )

                print("🔍 Mise à jour avec modification de la cover")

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
                struct BubbleUpdateWithoutCover: Encodable {
                    let name: String
                    let description: String?
                }

                let update = BubbleUpdateWithoutCover(
                    name: name,
                    description: description
                )

                print("🔍 Mise à jour sans modification de la cover")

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

    // MARK: - Shared Bubbles (Membership)

    /// Fetch bubbles where the user is a member (not the creator)
    func fetchSharedBubbles() async throws -> [Bubble] {
        guard let userId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 7, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté"
            ])
        }

        // First get the bubble IDs the user is a member of
        let memberships: [BubbleMember] = try await supabase
            .from("bubble_members")
            .select()
            .eq("user_id", value: userId.uuidString)
            .execute()
            .value

        guard !memberships.isEmpty else {
            return []
        }

        // Then fetch those bubbles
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

    /// Join a bubble as a member
    func joinBubble(bubbleId: UUID) async throws {
        guard let userId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 8, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté"
            ])
        }

        struct MemberInsert: Encodable {
            let bubble_id: UUID
            let user_id: UUID
        }

        let insert = MemberInsert(bubble_id: bubbleId, user_id: userId)

        try await supabase
            .from("bubble_members")
            .insert(insert)
            .execute()

        print("✅ Rejoint la bulle: \(bubbleId)")
    }

    /// Leave a bubble (remove membership)
    func leaveBubble(bubbleId: UUID) async throws {
        guard let userId = await AuthService.shared.currentUserID else {
            throw NSError(domain: "BubbleService", code: 9, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté"
            ])
        }

        try await supabase
            .from("bubble_members")
            .delete()
            .eq("bubble_id", value: bubbleId.uuidString)
            .eq("user_id", value: userId.uuidString)
            .execute()

        print("✅ Quitté la bulle: \(bubbleId)")
    }

    /// Check if user is a member of a bubble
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
}
