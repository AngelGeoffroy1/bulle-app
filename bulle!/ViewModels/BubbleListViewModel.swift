import Foundation
import SwiftUI
import Supabase
import PostgREST

@Observable
class BubbleListViewModel {
    var bubbles: [Bubble] = []
    var recentPhotos: [Photo] = []
    var isLoading: Bool = false
    var isLoadingPhotos: Bool = false
    var errorMessage: String?

    private let bubbleService = BubbleService.shared
    private let photoService = PhotoService.shared

    init() {
        Task {
            await loadBubbles()
            await loadRecentPhotos()
        }
    }

    // MARK: - Load Bubbles
    @MainActor
    func loadBubbles() async {
        isLoading = true
        errorMessage = nil

        do {
            bubbles = try await bubbleService.fetchUserBubbles()
        } catch {
            errorMessage = "Impossible de charger vos bulles"
            print("Error loading bubbles: \(error)")
        }

        isLoading = false
    }

    // MARK: - Load Recent Photos
    @MainActor
    func loadRecentPhotos() async {
        isLoadingPhotos = true

        do {
            recentPhotos = try await fetchRecentPhotosFromUserBubbles(limit: 10)
        } catch {
            print("Error loading recent photos: \(error)")
        }

        isLoadingPhotos = false
    }

    // MARK: - Refresh
    @MainActor
    func refresh() async {
        await loadBubbles()
        await loadRecentPhotos()
    }

    // MARK: - Fetch Recent Photos from User Bubbles
    private func fetchRecentPhotosFromUserBubbles(limit: Int) async throws -> [Photo] {
        // Récupérer les IDs des bulles de l'utilisateur
        let bubbleIds = bubbles.map { $0.id.uuidString }

        guard !bubbleIds.isEmpty else {
            return []
        }

        // Requête pour récupérer les dernières photos des bulles de l'utilisateur
        let photos: [Photo] = try await SupabaseManager.shared.client
            .from("photos")
            .select()
            .in("bubble_id", values: bubbleIds)
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value

        return photos
    }

    // MARK: - Delete Bubble
    @MainActor
    func deleteBubble(_ bubble: Bubble) async {
        do {
            try await bubbleService.deleteBubble(id: bubble.id)
            // Retirer de la liste locale
            bubbles.removeAll { $0.id == bubble.id }
        } catch {
            errorMessage = "Impossible de supprimer la bulle"
        }
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}
