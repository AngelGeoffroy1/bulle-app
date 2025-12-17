import Foundation
import SwiftUI
import Supabase
import PostgREST

// MARK: - BubbleListViewModel

/// ViewModel responsible for managing the list of user's bubbles and recent photos.
/// Handles loading, refreshing, and deleting bubbles.
@Observable
class BubbleListViewModel {
    
    // MARK: - Published Properties
    
    /// User's owned bubbles
    var bubbles: [Bubble] = []
    
    /// Recent photos from all user's bubbles
    var recentPhotos: [Photo] = []
    
    /// Loading state for bubbles
    var isLoading: Bool = false
    
    /// Loading state for photos
    var isLoadingPhotos: Bool = false
    
    /// Error message to display to user
    var errorMessage: String?

    // MARK: - Private Properties
    
    private let bubbleService = BubbleService.shared
    private let photoService = PhotoService.shared

    // MARK: - Initialization
    
    init() {
        Task {
            await loadBubbles()
            await loadRecentPhotos()
        }
    }

    // MARK: - Data Loading
    
    /// Loads all bubbles owned by the current user.
    @MainActor
    func loadBubbles() async {
        isLoading = true
        errorMessage = nil

        do {
            bubbles = try await bubbleService.fetchUserBubbles()
        } catch {
            errorMessage = "Impossible de charger vos bulles"
            print("❌ Error loading bubbles: \(error)")
        }

        isLoading = false
    }

    /// Loads recent photos from all user's bubbles.
    @MainActor
    func loadRecentPhotos() async {
        isLoadingPhotos = true

        do {
            recentPhotos = try await fetchRecentPhotosFromUserBubbles(limit: 10)
        } catch {
            print("❌ Error loading recent photos: \(error)")
        }

        isLoadingPhotos = false
    }

    /// Refreshes both bubbles and recent photos.
    @MainActor
    func refresh() async {
        await loadBubbles()
        await loadRecentPhotos()
    }

    // MARK: - Bubble Actions
    
    /// Deletes a bubble and removes it from the local list.
    /// - Parameter bubble: The bubble to delete
    @MainActor
    func deleteBubble(_ bubble: Bubble) async {
        do {
            try await bubbleService.deleteBubble(id: bubble.id)
            bubbles.removeAll { $0.id == bubble.id }
        } catch {
            errorMessage = "Impossible de supprimer la bulle"
        }
    }

    // MARK: - Error Handling
    
    /// Clears the current error message.
    func clearError() {
        errorMessage = nil
    }
    
    // MARK: - Private Methods
    
    /// Fetches recent photos from all of the user's bubbles.
    /// - Parameter limit: Maximum number of photos to fetch
    /// - Returns: Array of recent photos
    private func fetchRecentPhotosFromUserBubbles(limit: Int) async throws -> [Photo] {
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
}

