import Foundation
import SwiftUI

@Observable
class BubbleDetailViewModel {
    var bubble: Bubble?
    var photos: [Photo] = []
    var isLoading: Bool = false
    var isLoadingMore: Bool = false
    var errorMessage: String?
    var hasMorePhotos: Bool = true
    var isCreator: Bool = false

    private let bubbleService = BubbleService.shared
    private let photoService = PhotoService.shared
    private let realtimeService = RealtimeService.shared

    private var currentOffset: Int = 0

    // MARK: - Load Bubble
    @MainActor
    func loadBubble(bubbleId: UUID) async {
        isLoading = true
        errorMessage = nil

        do {
            bubble = try await bubbleService.fetchBubble(byId: bubbleId)

            if let bubble = bubble {
                isCreator = await bubbleService.isCreator(of: bubble)
                await loadPhotos()
                subscribeToRealtimeUpdates()
            }
        } catch {
            errorMessage = "Impossible de charger la bulle"
        }

        isLoading = false
    }

    // MARK: - Load Bubble by Share Token
    @MainActor
    func loadBubble(shareToken: String) async {
        isLoading = true
        errorMessage = nil

        do {
            bubble = try await bubbleService.fetchBubble(byShareToken: shareToken)

            if let bubble = bubble {
                isCreator = await bubbleService.isCreator(of: bubble)
                await loadPhotos()
                subscribeToRealtimeUpdates()
            }
        } catch {
            errorMessage = "Bulle introuvable"
        }

        isLoading = false
    }

    // MARK: - Load Photos
    @MainActor
    func loadPhotos() async {
        guard let bubbleId = bubble?.id else { return }

        do {
            let newPhotos = try await photoService.fetchPhotos(
                bubbleId: bubbleId,
                limit: Constants.Pagination.photosPerPage,
                offset: currentOffset
            )

            photos.append(contentsOf: newPhotos)
            currentOffset += newPhotos.count
            hasMorePhotos = newPhotos.count >= Constants.Pagination.photosPerPage
        } catch {
            errorMessage = "Impossible de charger les photos"
        }
    }

    // MARK: - Load More Photos
    @MainActor
    func loadMorePhotos() async {
        guard hasMorePhotos, !isLoadingMore else { return }

        isLoadingMore = true
        await loadPhotos()
        isLoadingMore = false
    }

    // MARK: - Refresh
    @MainActor
    func refresh() async {
        photos.removeAll()
        currentOffset = 0
        hasMorePhotos = true
        await loadPhotos()
    }

    // MARK: - Delete Bubble
    @MainActor
    func deleteBubble() async -> Bool {
        guard let bubbleId = bubble?.id else { return false }

        do {
            try await bubbleService.deleteBubble(id: bubbleId)
            return true
        } catch {
            errorMessage = "Impossible de supprimer la bulle"
            return false
        }
    }

    // MARK: - Download All Photos
    @MainActor
    func downloadAllPhotos() async -> [URL]? {
        guard let bubbleId = bubble?.id else { return nil }

        do {
            return try await photoService.downloadAllPhotos(from: bubbleId)
        } catch {
            errorMessage = "Erreur lors du téléchargement"
            return nil
        }
    }

    // MARK: - Subscribe to Realtime
    private func subscribeToRealtimeUpdates() {
        guard let bubbleId = bubble?.id else { return }

        realtimeService.subscribeToPhotos(bubbleId: bubbleId) { [weak self] newPhoto in
            Task { @MainActor in
                // Ajouter la nouvelle photo au début de la liste
                self?.photos.insert(newPhoto, at: 0)
            }
        }
    }

    // MARK: - Cleanup
    func cleanup() {
        guard let bubbleId = bubble?.id else { return }
        realtimeService.unsubscribe(channelName: "photos:\(bubbleId.uuidString)")
    }

    deinit {
        cleanup()
    }
}
