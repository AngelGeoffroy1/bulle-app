import Foundation
import Supabase

class CommentService {
    static let shared = CommentService()

    private let supabase = SupabaseManager.shared.client

    private init() {}

    // MARK: - Add Comment
    func addComment(
        photoId: UUID,
        authorName: String,
        content: String
    ) async throws -> Comment {
        struct CommentInsert: Encodable {
            let photo_id: UUID
            let author_name: String
            let content: String
        }

        let insert = CommentInsert(
            photo_id: photoId,
            author_name: authorName,
            content: content
        )

        let comment: Comment = try await supabase
            .from("comments")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value

        return comment
    }

    // MARK: - Fetch Comments
    func fetchComments(
        photoId: UUID,
        limit: Int = Constants.Pagination.commentsPerPage,
        offset: Int = 0
    ) async throws -> [Comment] {
        let comments: [Comment] = try await supabase
            .from("comments")
            .select()
            .eq("photo_id", value: photoId.uuidString)
            .order("created_at", ascending: true)
            .range(from: offset, to: offset + limit - 1)
            .execute()
            .value

        return comments
    }

    // MARK: - Delete Comment
    func deleteComment(id: UUID) async throws {
        try await supabase
            .from("comments")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    // MARK: - Get Comment Count
    func getCommentCount(photoId: UUID) async throws -> Int {
        let comments: [Comment] = try await supabase
            .from("comments")
            .select()
            .eq("photo_id", value: photoId.uuidString)
            .execute()
            .value

        return comments.count
    }
}
