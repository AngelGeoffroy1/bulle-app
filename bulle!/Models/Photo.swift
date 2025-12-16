import Foundation

struct Photo: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let bubbleId: UUID
    let storagePath: String
    let thumbnailPath: String?
    let originalFilename: String?
    let uploadedByName: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case bubbleId = "bubble_id"
        case storagePath = "storage_path"
        case thumbnailPath = "thumbnail_path"
        case originalFilename = "original_filename"
        case uploadedByName = "uploaded_by_name"
        case createdAt = "created_at"
    }
}

extension Photo {
    // Computed properties pour les URLs (seront définies dans le service)
    func imageURL(from storageService: StorageService) async -> URL? {
        return await storageService.getPublicURL(bucket: "bubble-photos", path: storagePath)
    }

    func thumbnailURL(from storageService: StorageService) async -> URL? {
        guard let thumbnailPath = thumbnailPath else { return nil }
        return await storageService.getPublicURL(bucket: "bubble-thumbnails", path: thumbnailPath)
    }
}
