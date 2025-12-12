import Foundation
import Supabase

class RealtimeService {
    static let shared = RealtimeService()

    private let supabase = SupabaseManager.shared.client
    private var channels: [String: RealtimeChannel] = [:]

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

        channel
            .on("postgres_changes", filter: ChannelFilter(
                event: "INSERT",
                schema: "public",
                table: "photos",
                filter: "bubble_id=eq.\(bubbleId.uuidString)"
            )) { message in
                do {
                    if let record = message.payload["record"] as? [String: Any] {
                        let jsonData = try JSONSerialization.data(withJSONObject: record)
                        let photo = try JSONDecoder().decode(Photo.self, from: jsonData)
                        onInsert(photo)
                    }
                } catch {
                    print("Error decoding photo: \(error)")
                }
            }
            .subscribe()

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

        channel
            .on("postgres_changes", filter: ChannelFilter(
                event: "INSERT",
                schema: "public",
                table: "comments",
                filter: "photo_id=eq.\(photoId.uuidString)"
            )) { message in
                do {
                    if let record = message.payload["record"] as? [String: Any] {
                        let jsonData = try JSONSerialization.data(withJSONObject: record)
                        let comment = try JSONDecoder().decode(Comment.self, from: jsonData)
                        onInsert(comment)
                    }
                } catch {
                    print("Error decoding comment: \(error)")
                }
            }
            .subscribe()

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

        // INSERT
        channel
            .on("postgres_changes", filter: ChannelFilter(
                event: "INSERT",
                schema: "public",
                table: "reactions",
                filter: "photo_id=eq.\(photoId.uuidString)"
            )) { message in
                do {
                    if let record = message.payload["record"] as? [String: Any] {
                        let jsonData = try JSONSerialization.data(withJSONObject: record)
                        let reaction = try JSONDecoder().decode(Reaction.self, from: jsonData)
                        onInsert(reaction)
                    }
                } catch {
                    print("Error decoding reaction: \(error)")
                }
            }

        // DELETE
        channel
            .on("postgres_changes", filter: ChannelFilter(
                event: "DELETE",
                schema: "public",
                table: "reactions",
                filter: "photo_id=eq.\(photoId.uuidString)"
            )) { message in
                if let oldRecord = message.payload["old"] as? [String: Any],
                   let idString = oldRecord["id"] as? String,
                   let id = UUID(uuidString: idString) {
                    onDelete(id)
                }
            }

        channel.subscribe()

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
        for (name, channel) in channels {
            Task {
                await channel.unsubscribe()
            }
        }
        channels.removeAll()
    }

    deinit {
        unsubscribeAll()
    }
}
