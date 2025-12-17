import Foundation
import Supabase

// MARK: - RealtimeService

/// Service for managing real-time subscriptions to database changes via Supabase Realtime.
/// Handles subscriptions for photos, comments, and reactions updates.
class RealtimeService {
    
    // MARK: - Singleton
    
    static let shared = RealtimeService()

    // MARK: - Properties
    
    private let supabase = SupabaseManager.shared.client
    private var channels: [String: RealtimeChannelV2] = [:]

    // MARK: - Initialization
    
    private init() {}

    // MARK: - Photo Subscriptions
    
    /// Subscribes to new photos added to a specific bubble.
    /// - Parameters:
    ///   - bubbleId: The UUID of the bubble to monitor
    ///   - onInsert: Callback triggered when a new photo is inserted
    func subscribeToPhotos(
        bubbleId: UUID,
        onInsert: @escaping (Photo) -> Void
    ) {
        let channelName = "photos:\(bubbleId.uuidString)"
        unsubscribe(channelName: channelName)

        let channel = supabase.channel(channelName)

        _ = channel.onPostgresChange(
            InsertAction.self,
            schema: "public",
            table: "photos",
            filter: "bubble_id=eq.\(bubbleId.uuidString)"
        ) { action in
            Task { @MainActor in
                guard let photo: Photo = Self.decode(from: action.record) else { return }
                onInsert(photo)
            }
        }

        subscribeChannel(channel, name: channelName)
    }

    // MARK: - Comment Subscriptions
    
    /// Subscribes to new comments added to a specific photo.
    /// - Parameters:
    ///   - photoId: The UUID of the photo to monitor
    ///   - onInsert: Callback triggered when a new comment is inserted
    func subscribeToComments(
        photoId: UUID,
        onInsert: @escaping (Comment) -> Void
    ) {
        let channelName = "comments:\(photoId.uuidString)"
        unsubscribe(channelName: channelName)

        let channel = supabase.channel(channelName)

        _ = channel.onPostgresChange(
            InsertAction.self,
            schema: "public",
            table: "comments",
            filter: "photo_id=eq.\(photoId.uuidString)"
        ) { action in
            Task { @MainActor in
                guard let comment: Comment = Self.decode(from: action.record) else { return }
                onInsert(comment)
            }
        }

        subscribeChannel(channel, name: channelName)
    }

    // MARK: - Reaction Subscriptions
    
    /// Subscribes to reaction changes (insert and delete) on a specific photo.
    /// - Parameters:
    ///   - photoId: The UUID of the photo to monitor
    ///   - onInsert: Callback triggered when a reaction is added
    ///   - onDelete: Callback triggered when a reaction is removed (returns the deleted reaction's ID)
    func subscribeToReactions(
        photoId: UUID,
        onInsert: @escaping (Reaction) -> Void,
        onDelete: @escaping (UUID) -> Void
    ) {
        let channelName = "reactions:\(photoId.uuidString)"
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
                guard let reaction: Reaction = Self.decode(from: action.record) else { return }
                onInsert(reaction)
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
                guard let reaction: Reaction = Self.decode(from: action.oldRecord) else { return }
                onDelete(reaction.id)
            }
        }

        subscribeChannel(channel, name: channelName)
    }

    // MARK: - Unsubscribe
    
    /// Unsubscribes from a specific channel.
    /// - Parameter channelName: The name of the channel to unsubscribe from
    func unsubscribe(channelName: String) {
        if let channel = channels[channelName] {
            Task {
                await channel.unsubscribe()
            }
            channels.removeValue(forKey: channelName)
        }
    }

    /// Unsubscribes from all active channels.
    func unsubscribeAll() {
        Task {
            for (_, channel) in channels {
                await channel.unsubscribe()
            }
            channels.removeAll()
        }
    }

    // MARK: - Private Helpers
    
    /// Decodes a dictionary from Supabase Realtime into a Decodable type.
    /// - Parameters:
    ///   - type: The type to decode to (inferred from context)
    ///   - dictionary: The dictionary from the Postgres change action
    /// - Returns: The decoded object, or nil if decoding fails
    private static func decode<T: Decodable>(from dictionary: [String: Any]) -> T? {
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: dictionary)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(T.self, from: jsonData)
        } catch {
            print("❌ Error decoding \(T.self): \(error)")
            return nil
        }
    }
    
    /// Subscribes to a channel and stores it for later cleanup.
    /// - Parameters:
    ///   - channel: The Realtime channel to subscribe to
    ///   - name: The channel name for storage
    private func subscribeChannel(_ channel: RealtimeChannelV2, name: String) {
        Task {
            do {
                try await channel.subscribeWithError()
            } catch {
                print("❌ Error subscribing to \(name): \(error)")
            }
        }
        channels[name] = channel
    }

    // MARK: - Deinitialization
    
    deinit {
        unsubscribeAll()
    }
}
