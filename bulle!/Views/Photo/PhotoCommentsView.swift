import SwiftUI

struct PhotoCommentsView: View {
    @Bindable var viewModel: PhotoDetailViewModel
    @State private var newCommentText = ""
    @State private var authorName = UserDefaults.standard.string(forKey: "com.bulle.userName") ?? ""
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Liste des commentaires
                if viewModel.comments.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 50))
                            .foregroundStyle(Color.bubbleTextTertiary)

                        Text("Aucun commentaire")
                            .font(.bubbleTitle3)
                            .foregroundStyle(Color.bubbleTextPrimary)

                        Text("Soyez le premier à commenter")
                            .font(.bubbleBody)
                            .foregroundStyle(Color.bubbleTextSecondary)
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            ForEach(viewModel.comments) { comment in
                                CommentRow(comment: comment)
                            }
                        }
                        .padding()
                    }
                }

                Divider()

                // Champ de texte pour nouveau commentaire
                HStack(spacing: 12) {
                    // Avatar
                    Circle()
                        .fill(Color.bubbleAccent.opacity(0.2))
                        .frame(width: 36, height: 36)
                        .overlay {
                            Text(authorName.isEmpty ? "?" : String(authorName.prefix(1).uppercased()))
                                .font(.bubbleCallout.weight(.semibold))
                                .foregroundStyle(Color.bubbleAccent)
                        }

                    // Champ de texte
                    TextField("Ajouter un commentaire...", text: $newCommentText, axis: .vertical)
                        .font(.bubbleBody)
                        .lineLimit(1...4)
                        .focused($isTextFieldFocused)

                    // Bouton envoyer
                    Button {
                        sendComment()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundStyle(
                                newCommentText.isEmpty || authorName.isEmpty
                                    ? Color.bubbleTextTertiary
                                    : Color.bubbleAccent
                            )
                    }
                    .disabled(newCommentText.isEmpty || authorName.isEmpty)
                }
                .padding()
                .background(Color.bubbleCardBackground)
            }
            .navigationTitle("Commentaires")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if authorName.isEmpty {
                        Button("Nom") {
                            promptForName()
                        }
                        .font(.bubbleBody)
                    }
                }
            }
        }
        .onAppear {
            if authorName.isEmpty {
                promptForName()
            }
        }
    }

    private func sendComment() {
        guard !newCommentText.isEmpty, !authorName.isEmpty else { return }

        Task {
            await viewModel.addComment(authorName: authorName, content: newCommentText)
            newCommentText = ""
        }
    }

    private func promptForName() {
        // Cette fonctionnalité nécessiterait un alert custom ou un TextField dans une sheet
        // Pour l'instant on suppose que l'utilisateur entre son nom dans les settings
    }
}

// Ligne de commentaire
struct CommentRow: View {
    let comment: Comment

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Avatar
            Circle()
                .fill(Color.bubbleAccent.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Text(comment.authorInitials)
                        .font(.bubbleCallout.weight(.semibold))
                        .foregroundStyle(Color.bubbleAccent)
                }

            VStack(alignment: .leading, spacing: 4) {
                // Nom et temps
                HStack(spacing: 8) {
                    Text(comment.authorName)
                        .font(.bubbleCallout.weight(.semibold))
                        .foregroundStyle(Color.bubbleTextPrimary)

                    Text(comment.relativeTime)
                        .font(.bubbleCaption)
                        .foregroundStyle(Color.bubbleTextTertiary)
                }

                // Contenu
                Text(comment.content)
                    .font(.bubbleBody)
                    .foregroundStyle(Color.bubbleTextPrimary)
            }
        }
    }
}

#Preview {
    PhotoCommentsView(
        viewModel: PhotoDetailViewModel(
            photo: Photo(
                id: UUID(),
                bubbleId: UUID(),
                storagePath: "test.jpg",
                thumbnailPath: "test_thumb.jpg",
                originalFilename: "test.jpg",
                uploadedByName: "Test",
                createdAt: Date()
            )
        )
    )
}
