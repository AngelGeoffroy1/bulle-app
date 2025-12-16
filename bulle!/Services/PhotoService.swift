import Foundation
import UIKit
import Supabase

class PhotoService {
    static let shared = PhotoService()

    private let supabase = SupabaseManager.shared.client
    private let storageService = StorageService.shared

    private init() {}

    // MARK: - Upload Photo
    func uploadPhoto(
        image: UIImage,
        bubbleId: UUID,
        uploaderName: String?,
        originalFilename: String? = nil
    ) async throws -> Photo {
        // Vérifier l'authentification
        guard let userId = await AuthService.shared.currentUserID else {
            print("❌ Utilisateur non connecté pour l'upload de photo")
            throw NSError(domain: "PhotoService", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Vous devez être connecté pour ajouter des photos"
            ])
        }

        print("✅ Upload photo - Utilisateur: \(userId)")
        print("📸 Upload photo vers bulle: \(bubbleId)")

        // Récupérer le prénom de l'utilisateur depuis la base de données
        let userFirstName: String?
        do {
            let currentUser = try await AuthService.shared.getCurrentUser()
            userFirstName = currentUser?.firstName
            print("✅ Prénom de l'utilisateur récupéré: \(userFirstName ?? "aucun")")
        } catch {
            print("⚠️ Erreur récupération du prénom utilisateur: \(error)")
            userFirstName = uploaderName // Fallback sur le paramètre
        }

        // Générer un ID unique pour la photo
        let photoID = UUID()

        // Upload l'image et sa thumbnail
        print("⬆️ Upload de l'image dans le storage...")
        let (photoPath, thumbnailPath) = try await storageService.uploadPhotoWithThumbnail(
            image: image,
            photoID: photoID
        )
        print("✅ Image uploadée: \(photoPath)")

        // Créer l'entrée dans la base de données
        struct PhotoInsert: Encodable {
            let id: UUID
            let bubble_id: UUID
            let storage_path: String
            let thumbnail_path: String
            let original_filename: String?
            let uploaded_by_name: String?
        }

        let insert = PhotoInsert(
            id: photoID,
            bubble_id: bubbleId,
            storage_path: photoPath,
            thumbnail_path: thumbnailPath,
            original_filename: originalFilename,
            uploaded_by_name: userFirstName
        )

        print("💾 Insertion dans la base de données...")
        do {
            let photo: Photo = try await supabase
                .from("photos")
                .insert(insert)
                .select()
                .single()
                .execute()
                .value

            print("✅ Photo créée avec succès: \(photo.id)")
            return photo
        } catch {
            print("❌ Erreur insertion photo: \(error)")
            print("❌ Type d'erreur: \(type(of: error))")
            throw error
        }
    }

    // MARK: - Fetch Photos
    func fetchPhotos(
        bubbleId: UUID,
        limit: Int = Constants.Pagination.photosPerPage,
        offset: Int = 0
    ) async throws -> [Photo] {
        let photos: [Photo] = try await supabase
            .from("photos")
            .select()
            .eq("bubble_id", value: bubbleId.uuidString)
            .order("created_at", ascending: false)
            .range(from: offset, to: offset + limit - 1)
            .execute()
            .value

        return photos
    }

    // MARK: - Fetch Single Photo
    func fetchPhoto(id: UUID) async throws -> Photo {
        let photo: Photo = try await supabase
            .from("photos")
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value

        return photo
    }

    // MARK: - Delete Photo
    func deletePhoto(id: UUID) async throws {
        // D'abord récupérer la photo pour avoir les chemins de storage
        let photo = try await fetchPhoto(id: id)

        // Supprimer les fichiers du storage
        try await storageService.deleteImage(
            bucket: Constants.Storage.photosBucket,
            path: photo.storagePath
        )

        if let thumbnailPath = photo.thumbnailPath {
            try await storageService.deleteImage(
                bucket: Constants.Storage.thumbnailsBucket,
                path: thumbnailPath
            )
        }

        // Supprimer l'entrée de la base de données
        try await supabase
            .from("photos")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    // MARK: - Get Photo URL
    func getPhotoURL(storagePath: String) async -> URL? {
        return await storageService.getPublicURL(
            bucket: Constants.Storage.photosBucket,
            path: storagePath
        )
    }

    // MARK: - Get Thumbnail URL
    func getThumbnailURL(thumbnailPath: String) async -> URL? {
        return await storageService.getPublicURL(
            bucket: Constants.Storage.thumbnailsBucket,
            path: thumbnailPath
        )
    }

    // MARK: - Download All Photos
    func downloadAllPhotos(from bubbleId: UUID) async throws -> [URL] {
        // Récupérer toutes les photos de la bulle
        var allPhotos: [Photo] = []
        var offset = 0
        let limit = 100

        while true {
            let photos = try await fetchPhotos(bubbleId: bubbleId, limit: limit, offset: offset)
            allPhotos.append(contentsOf: photos)

            if photos.count < limit {
                break
            }
            offset += limit
        }

        // Télécharger chaque photo
        var downloadedURLs: [URL] = []

        for photo in allPhotos {
            do {
                let data = try await storageService.downloadImage(
                    bucket: Constants.Storage.photosBucket,
                    path: photo.storagePath
                )

                // Sauvegarder dans le répertoire temporaire
                let filename = photo.originalFilename ?? "\(photo.id.uuidString).jpg"
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(bubbleId.uuidString)
                    .appendingPathComponent(filename)

                // Créer le répertoire si nécessaire
                try FileManager.default.createDirectory(
                    at: tempURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )

                // Écrire le fichier
                try data.write(to: tempURL)
                downloadedURLs.append(tempURL)

            } catch {
                print("Erreur lors du téléchargement de \(photo.id): \(error)")
                // Continuer avec les autres photos
            }
        }

        return downloadedURLs
    }
}
