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
    var totalPhotoCount: Int = 0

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
                await loadTotalPhotoCount()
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
                await loadTotalPhotoCount()
                await loadPhotos()
                subscribeToRealtimeUpdates()
            }
        } catch {
            errorMessage = "Bulle introuvable"
        }

        isLoading = false
    }

    // MARK: - Load Total Photo Count
    @MainActor
    func loadTotalPhotoCount() async {
        guard let bubbleId = bubble?.id else { return }
        guard !Task.isCancelled else { return }

        do {
            totalPhotoCount = try await bubbleService.getBubblePhotoCount(bubbleId: bubbleId)
        } catch {
            // Ignorer les erreurs d'annulation
            if (error as NSError).code == NSURLErrorCancelled {
                return
            }
            print("❌ Erreur chargement du nombre de photos: \(error)")
        }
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
        print("🔄 Début du refresh")
        
        // Vérifier si la tâche a été annulée
        guard !Task.isCancelled else { return }
        
        currentOffset = 0
        hasMorePhotos = true

        // Charger les nouvelles photos
        do {
            guard let bubbleId = bubble?.id else { return }

            let newPhotos = try await photoService.fetchPhotos(
                bubbleId: bubbleId,
                limit: Constants.Pagination.photosPerPage,
                offset: 0
            )
            
            // Vérifier si la tâche a été annulée après l'appel async
            guard !Task.isCancelled else { return }

            // Remplacer toutes les photos par les nouvelles
            photos = newPhotos
            currentOffset = newPhotos.count
            hasMorePhotos = newPhotos.count >= Constants.Pagination.photosPerPage

            print("✅ Refresh terminé - \(newPhotos.count) photos chargées")
            
            // Recharger le nombre total de photos APRÈS avoir chargé les photos
            // pour éviter les conditions de concurrence
            await loadTotalPhotoCount()
            
        } catch {
            // Ignorer les erreurs d'annulation
            if (error as NSError).code == NSURLErrorCancelled {
                print("⚠️ Refresh annulé")
                return
            }
            print("❌ Erreur lors du refresh: \(error)")
            errorMessage = "Impossible de charger les photos"
        }
    }

    // MARK: - Refresh Bubble Info
    @MainActor
    func refreshBubbleInfo() async {
        guard let bubbleId = bubble?.id else { return }

        print("🔄 Rafraîchissement des informations de la bulle")

        do {
            bubble = try await bubbleService.fetchBubble(byId: bubbleId)
            print("✅ Informations de la bulle mises à jour")
        } catch {
            print("❌ Erreur lors du rafraîchissement de la bulle: \(error)")
            errorMessage = "Impossible de rafraîchir les informations"
        }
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
                // Incrémenter le compteur
                if let count = self?.totalPhotoCount {
                    self?.totalPhotoCount = count + 1
                }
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
