import Foundation
import SwiftUI
import Supabase
import PostgREST

// Notification pour signaler qu'une bulle a été rejointe
extension Notification.Name {
    static let bubbleJoined = Notification.Name("bubbleJoined")
}

@Observable
class SharedBubblesViewModel {
    var bubbles: [Bubble] = []
    var recentPhotos: [Photo] = []
    var isLoading: Bool = false
    var isLoadingPhotos: Bool = false
    var errorMessage: String?

    private let bubbleService = BubbleService.shared
    private let photoService = PhotoService.shared

    init() {
        Task {
            await loadSharedBubbles()
            await loadRecentPhotos()
        }
    }

    // MARK: - Load Shared Bubbles
    @MainActor
    func loadSharedBubbles() async {
        isLoading = true
        errorMessage = nil

        do {
            bubbles = try await bubbleService.fetchSharedBubbles()
        } catch {
            errorMessage = "Impossible de charger les bulles partagées"
            print("Error loading shared bubbles: \(error)")
        }

        isLoading = false
    }

    // MARK: - Load Recent Photos
    @MainActor
    func loadRecentPhotos() async {
        isLoadingPhotos = true

        do {
            recentPhotos = try await fetchRecentPhotosFromSharedBubbles(limit: 10)
        } catch {
            print("Error loading recent photos from shared bubbles: \(error)")
        }

        isLoadingPhotos = false
    }

    // MARK: - Fetch Recent Photos from Shared Bubbles
    private func fetchRecentPhotosFromSharedBubbles(limit: Int) async throws -> [Photo] {
        let bubbleIds = bubbles.map { $0.id.uuidString }

        guard !bubbleIds.isEmpty else {
            return []
        }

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

    // MARK: - Refresh
    @MainActor
    func refresh() async {
        await loadSharedBubbles()
        await loadRecentPhotos()
    }

    // MARK: - Leave Bubble
    @MainActor
    func leaveBubble(_ bubble: Bubble) async {
        do {
            try await bubbleService.leaveBubble(bubbleId: bubble.id)
            bubbles.removeAll { $0.id == bubble.id }
        } catch {
            errorMessage = "Impossible de quitter la bulle"
        }
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
    
    // MARK: - Notify Bubble Joined
    static func notifyBubbleJoined() {
        NotificationCenter.default.post(name: .bubbleJoined, object: nil)
    }
}
