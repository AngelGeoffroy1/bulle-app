import Foundation
import SwiftUI

@Observable
class BubbleListViewModel {
    var bubbles: [Bubble] = []
    var isLoading: Bool = false
    var errorMessage: String?

    private let bubbleService = BubbleService.shared

    init() {
        Task {
            await loadBubbles()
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

    // MARK: - Refresh
    @MainActor
    func refresh() async {
        await loadBubbles()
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
