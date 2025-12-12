import Foundation
import SwiftUI

@Observable
class PhotoDetailViewModel {
    var photo: Photo
    var comments: [Comment] = []
    var reactions: [Reaction] = []
    var groupedReactions: [String: Int] = [:]
    var isLoading: Bool = false
    var errorMessage: String?

    private let commentService = CommentService.shared
    private let reactionService = ReactionService.shared
    private let realtimeService = RealtimeService.shared

    init(photo: Photo) {
        self.photo = photo
        Task {
            await loadCommentsAndReactions()
            subscribeToRealtimeUpdates()
        }
    }

    // MARK: - Load Comments and Reactions
    @MainActor
    func loadCommentsAndReactions() async {
        isLoading = true

        async let commentsTask = commentService.fetchComments(photoId: photo.id)
        async let reactionsTask = reactionService.fetchReactions(photoId: photo.id)

        do {
            comments = try await commentsTask
            reactions = try await reactionsTask
            updateGroupedReactions()
        } catch {
            errorMessage = "Impossible de charger les données"
        }

        isLoading = false
    }

    // MARK: - Add Comment
    @MainActor
    func addComment(authorName: String, content: String) async {
        guard !content.isEmpty, !authorName.isEmpty else { return }

        do {
            let newComment = try await commentService.addComment(
                photoId: photo.id,
                authorName: authorName,
                content: content
            )
            comments.append(newComment)
        } catch {
            errorMessage = "Impossible d'ajouter le commentaire"
        }
    }

    // MARK: - Toggle Reaction
    @MainActor
    func toggleReaction(emoji: String, reactorName: String?) async {
        do {
            let added = try await reactionService.toggleReaction(
                photoId: photo.id,
                emoji: emoji,
                reactorName: reactorName
            )

            // Mettre à jour localement
            if added {
                // Simuler l'ajout (sera confirmé par realtime)
                let deviceId = DeviceIdentifier.shared.id
                let newReaction = Reaction(
                    id: UUID(),
                    photoId: photo.id,
                    emoji: emoji,
                    reactorName: reactorName,
                    deviceId: deviceId,
                    createdAt: Date()
                )
                reactions.append(newReaction)
            } else {
                // Retirer la réaction locale
                let deviceId = DeviceIdentifier.shared.id
                reactions.removeAll { $0.emoji == emoji && $0.deviceId == deviceId }
            }

            updateGroupedReactions()
        } catch {
            errorMessage = "Impossible d'ajouter la réaction"
        }
    }

    // MARK: - Update Grouped Reactions
    private func updateGroupedReactions() {
        groupedReactions = reactionService.groupReactions(reactions)
    }

    // MARK: - Has User Reacted
    func hasUserReacted(emoji: String) -> Bool {
        let deviceId = DeviceIdentifier.shared.id
        return reactions.contains { $0.emoji == emoji && $0.deviceId == deviceId }
    }

    // MARK: - Subscribe to Realtime
    private func subscribeToRealtimeUpdates() {
        // Subscribe to comments
        realtimeService.subscribeToComments(photoId: photo.id) { [weak self] newComment in
            Task { @MainActor in
                self?.comments.append(newComment)
            }
        }

        // Subscribe to reactions
        realtimeService.subscribeToReactions(
            photoId: photo.id,
            onInsert: { [weak self] newReaction in
                Task { @MainActor in
                    self?.reactions.append(newReaction)
                    self?.updateGroupedReactions()
                }
            },
            onDelete: { [weak self] deletedId in
                Task { @MainActor in
                    self?.reactions.removeAll { $0.id == deletedId }
                    self?.updateGroupedReactions()
                }
            }
        )
    }

    // MARK: - Cleanup
    func cleanup() {
        realtimeService.unsubscribe(channelName: "comments:\(photo.id.uuidString)")
        realtimeService.unsubscribe(channelName: "reactions:\(photo.id.uuidString)")
    }

    deinit {
        cleanup()
    }
}
