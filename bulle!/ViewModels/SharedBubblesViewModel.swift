import Foundation
import SwiftUI

// Notification pour signaler qu'une bulle a été rejointe
extension Notification.Name {
    static let bubbleJoined = Notification.Name("bubbleJoined")
}

@Observable
class SharedBubblesViewModel {
    var bubbles: [Bubble] = []
    var isLoading: Bool = false
    var errorMessage: String?

    private let bubbleService = BubbleService.shared

    init() {
        Task {
            await loadSharedBubbles()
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

    // MARK: - Refresh
    @MainActor
    func refresh() async {
        await loadSharedBubbles()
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
