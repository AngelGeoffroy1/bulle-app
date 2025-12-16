import Foundation
import Supabase

class RealtimeService {
    static let shared = RealtimeService()

    private let supabase = SupabaseManager.shared.client
    private var channels: [String: RealtimeChannelV2] = [:]

    private init() {}

    // MARK: - Subscribe to Photos
    func subscribeToPhotos(
        bubbleId: UUID,
        onInsert: @escaping (Photo) -> Void
    ) {
        let channelName = "photos:\(bubbleId.uuidString)"

        // Unsubscribe si déjà souscrit
        unsubscribe(channelName: channelName)

        let channel = supabase.channel(channelName)

        _ = channel.onPostgresChange(
            InsertAction.self,
            schema: "public",
            table: "photos",
            filter: "bubble_id=eq.\(bubbleId.uuidString)"
        ) { action in
            Task { @MainActor in
                do {
                    let jsonData = try JSONSerialization.data(withJSONObject: action.record)
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    decoder.dateDecodingStrategy = .iso8601
                    let photo = try decoder.decode(Photo.self, from: jsonData)
                    onInsert(photo)
                } catch {
                    print("Error decoding photo: \(error)")
                }
            }
        }

        Task {
            do {
                try await channel.subscribeWithError()
            } catch {
                print("Error subscribing to photos: \(error)")
            }
        }

        channels[channelName] = channel
    }

    // MARK: - Subscribe to Comments
    func subscribeToComments(
        photoId: UUID,
        onInsert: @escaping (Comment) -> Void
    ) {
        let channelName = "comments:\(photoId.uuidString)"

        // Unsubscribe si déjà souscrit
        unsubscribe(channelName: channelName)

        let channel = supabase.channel(channelName)

        _ = channel.onPostgresChange(
            InsertAction.self,
            schema: "public",
            table: "comments",
            filter: "photo_id=eq.\(photoId.uuidString)"
        ) { action in
            Task { @MainActor in
                do {
                    let jsonData = try JSONSerialization.data(withJSONObject: action.record)
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    decoder.dateDecodingStrategy = .iso8601
                    let comment = try decoder.decode(Comment.self, from: jsonData)
                    onInsert(comment)
                } catch {
                    print("Error decoding comment: \(error)")
                }
            }
        }

        Task {
            do {
                try await channel.subscribeWithError()
            } catch {
                print("Error subscribing to comments: \(error)")
            }
        }

        channels[channelName] = channel
    }

    // MARK: - Subscribe to Reactions
    func subscribeToReactions(
        photoId: UUID,
        onInsert: @escaping (Reaction) -> Void,
        onDelete: @escaping (UUID) -> Void
    ) {
        let channelName = "reactions:\(photoId.uuidString)"

        // Unsubscribe si déjà souscrit
        unsubscribe(channelName: channelName)

        let channel = supabase.channel(channelName)

        // Subscribe to INSERT
        _ = channel.onPostgresChange(
            InsertAction.self,
            schema: "public",
            table: "reactions",
            filter: "photo_id=eq.\(photoId.uuidString)"
        ) { action in
            Task { @MainActor in
                do {
                    let jsonData = try JSONSerialization.data(withJSONObject: action.record)
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    decoder.dateDecodingStrategy = .iso8601
                    let reaction = try decoder.decode(Reaction.self, from: jsonData)
                    onInsert(reaction)
                } catch {
                    print("Error decoding reaction: \(error)")
                }
            }
        }

        // Subscribe to DELETE
        _ = channel.onPostgresChange(
            DeleteAction.self,
            schema: "public",
            table: "reactions",
            filter: "photo_id=eq.\(photoId.uuidString)"
        ) { action in
            Task { @MainActor in
                do {
                    let jsonData = try JSONSerialization.data(withJSONObject: action.oldRecord)
                    let decoder = JSONDecoder()
                    decoder.keyDecodingStrategy = .convertFromSnakeCase
                    decoder.dateDecodingStrategy = .iso8601
                    let reaction = try decoder.decode(Reaction.self, from: jsonData)
                    onDelete(reaction.id)
                } catch {
                    print("Error decoding deleted reaction: \(error)")
                }
            }
        }

        Task {
            do {
                try await channel.subscribeWithError()
            } catch {
                print("Error subscribing to reactions: \(error)")
            }
        }

        channels[channelName] = channel
    }

    // MARK: - Unsubscribe
    func unsubscribe(channelName: String) {
        if let channel = channels[channelName] {
            Task {
                await channel.unsubscribe()
            }
            channels.removeValue(forKey: channelName)
        }
    }

    // MARK: - Unsubscribe All
    func unsubscribeAll() {
        Task {
            for (_, channel) in channels {
                await channel.unsubscribe()
            }
            channels.removeAll()
        }
    }

    deinit {
        unsubscribeAll()
    }
}
