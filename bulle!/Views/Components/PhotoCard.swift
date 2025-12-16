import SwiftUI

struct PhotoCard: View {
    let photo: Photo
    @State private var image: UIImage?
    @State private var isLoading = true
    @State private var reactions: [Reaction] = []
    @State private var showReactionPicker = false
    @State private var reactorName = UserDefaults.standard.string(forKey: "com.bulle.userName") ?? ""
    @State private var reactionAnimationScale: CGFloat = 1.0
    @State private var showReactionEmoji: String? = nil

    var reactionCounts: [String: Int] {
        ReactionService.shared.groupReactions(reactions)
    }

    var totalReactions: Int {
        reactions.count
    }

    var body: some View {
        // Image avec réactions en overlay
        GeometryReader { geometry in
            ZStack {
                // Image
                Group {
                    if let image = image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    } else if isLoading {
                        Rectangle()
                            .fill(Color.bubbleCardBackground)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .overlay {
                                ProgressView()
                            }
                    } else {
                        Rectangle()
                            .fill(Color.bubbleCardBackground)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .overlay {
                                Image(systemName: "photo")
                                    .foregroundStyle(Color.bubbleTextTertiary)
                            }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12))

                // Label auteur en haut à gauche
                if let authorName = photo.uploadedByName, !authorName.isEmpty {
                    VStack {
                        HStack {
                            Text(authorName)
                                .font(.spaceGrotesk(10))
                                .foregroundStyle(.white.opacity(0.6))
                                .padding(8)

                            Spacer()
                        }
                        Spacer()
                    }
                }

                // Réactions en overlay en bas
                if totalReactions > 0 {
                    VStack {
                        Spacer()
                        HStack {
                            HStack(spacing: 4) {
                                ForEach(Array(reactionCounts.keys.prefix(3)), id: \.self) { emoji in
                                    Text(emoji)
                                        .font(.caption)
                                }

                                Text("\(totalReactions)")
                                    .font(.bubbleCaption)
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.6))
                            .clipShape(Capsule())
                            .padding(8)

                            Spacer()
                        }
                    }
                }
                
                // Animation emoji flottant lors d'ajout de réaction
                if let emoji = showReactionEmoji {
                    Text(emoji)
                        .font(.system(size: 60))
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.5).combined(with: .opacity),
                            removal: .scale(scale: 1.5).combined(with: .opacity)
                        ))
                }
            }
            .onLongPressGesture(minimumDuration: 0.5) {
                print("👆 Long press sur photo: \(photo.id)")
                showReactionPicker = true
            }
        }
        .scaleEffect(reactionAnimationScale)
        .aspectRatio(3/4, contentMode: .fit)
        .task(id: photo.id) {
            await loadImage()
            await loadReactions()
        }
        .sheet(isPresented: $showReactionPicker) {
            ReactionPickerView(photo: photo, onReactionAdded: { emoji in
                // Fermer la sheet
                showReactionPicker = false
                
                // Déclencher l'animation après la fermeture
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    // Afficher l'emoji flottant
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                        showReactionEmoji = emoji
                    }
                    
                    // Animation de pulse
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                        reactionAnimationScale = 1.1
                    }
                    
                    // Retour à la normale
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            reactionAnimationScale = 1.0
                        }
                    }
                    
                    // Cacher l'emoji flottant
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        withAnimation(.easeOut(duration: 0.3)) {
                            showReactionEmoji = nil
                        }
                    }
                }
                
                // Recharger les réactions
                Task {
                    await loadReactions()
                }
            })
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private func loadImage() async {
        // Vérifier si la tâche a été annulée
        guard !Task.isCancelled else { return }
        
        isLoading = true

        // Charger la thumbnail avec le cache
        if let thumbnailPath = photo.thumbnailPath {
            // Vérifier à nouveau après l'appel async
            guard !Task.isCancelled else { return }
            
            if let loadedImage = await ImageCacheService.shared.loadThumbnail(path: thumbnailPath) {
                await MainActor.run {
                    self.image = loadedImage
                }
            }
        }

        isLoading = false
    }

    private func loadReactions() async {
        // Vérifier si la tâche a été annulée
        guard !Task.isCancelled else { return }
        
        do {
            let fetchedReactions = try await ReactionService.shared.fetchReactions(photoId: photo.id)
            
            // Vérifier à nouveau après l'appel async
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
                reactions = fetchedReactions
            }
        } catch {
            // Ignorer les erreurs d'annulation
            if (error as NSError).code == NSURLErrorCancelled {
                return
            }
            print("❌ Erreur chargement réactions: \(error)")
        }
    }
}

struct ReactionPickerView: View {
    let photo: Photo
    let onReactionAdded: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var reactorName = UserDefaults.standard.string(forKey: "com.bulle.userName") ?? ""
    @State private var comments: [Comment] = []
    @State private var newCommentText = ""
    @State private var isLoadingComments = true
    @FocusState private var isCommentFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Section réactions
            VStack(spacing: 12) {
                Text("Ajouter une réaction")
                    .font(.bubbleHeadline)
                    .foregroundStyle(Color.bubbleTextPrimary)

                HStack(spacing: 20) {
                    ForEach(ReactionEmoji.allCases, id: \.self) { reactionEmoji in
                        Button {
                            Task {
                                await addReaction(emoji: reactionEmoji.emoji)
                            }
                        } label: {
                            Text(reactionEmoji.emoji)
                                .font(.system(size: 40))
                        }
                    }
                }
            }
            .padding()

            Divider()
                .opacity(0.3)

            // Section commentaires
            VStack(alignment: .leading, spacing: 12) {
                Text("Commentaires")
                    .font(.bubbleHeadline)
                    .foregroundStyle(Color.bubbleTextPrimary)
                    .padding(.horizontal)
                    .padding(.top, 12)

                // Liste des commentaires
                if isLoadingComments {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding()
                } else if comments.isEmpty {
                    VStack {
                        Spacer()
                        Text("Aucun commentaire pour le moment")
                            .font(.bubbleBody)
                            .foregroundStyle(Color.bubbleTextSecondary)
                            .frame(maxWidth: .infinity)
                        Spacer()
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 16) {
                            ForEach(comments) { comment in
                                CommentRow(comment: comment)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    }
                    .frame(maxHeight: .infinity)
                }
            }

            Divider()
                .opacity(0.3)

            // Champ de saisie du commentaire
            HStack(alignment: .bottom, spacing: 12) {
                TextField("Écrire un commentaire...", text: $newCommentText, axis: .vertical)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .focused($isCommentFieldFocused)
                    .lineLimit(1...4)
                    .multilineTextAlignment(.leading)

                Button {
                    Task {
                        await addComment()
                    }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(newCommentText.isEmpty ? Color.bubbleTextTertiary : Color.bubbleAccent)
                }
                .disabled(newCommentText.isEmpty)
            }
            .padding()
        }
        .background(.ultraThinMaterial)
        .task {
            await loadComments()
        }
    }

    private func addReaction(emoji: String) async {
        do {
            _ = try await ReactionService.shared.toggleReaction(
                photoId: photo.id,
                emoji: emoji,
                reactorName: reactorName.isEmpty ? nil : reactorName
            )
            print("✅ Réaction ajoutée: \(emoji)")
            onReactionAdded(emoji)
        } catch {
            print("❌ Erreur ajout réaction: \(error)")
        }
    }

    private func loadComments() async {
        isLoadingComments = true
        do {
            let fetchedComments = try await CommentService.shared.fetchComments(photoId: photo.id)
            await MainActor.run {
                comments = fetchedComments
                isLoadingComments = false
            }
        } catch {
            print("❌ Erreur chargement commentaires: \(error)")
            await MainActor.run {
                isLoadingComments = false
            }
        }
    }

    private func addComment() async {
        let commentText = newCommentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !commentText.isEmpty else { return }

        let authorName = reactorName.isEmpty ? "Anonyme" : reactorName

        do {
            _ = try await CommentService.shared.addComment(
                photoId: photo.id,
                authorName: authorName,
                content: commentText
            )
            print("✅ Commentaire ajouté")

            // Recharger les commentaires
            await loadComments()

            // Effacer le champ
            await MainActor.run {
                newCommentText = ""
                isCommentFieldFocused = false
            }
        } catch {
            print("❌ Erreur ajout commentaire: \(error)")
        }
    }
}

// Vue pour afficher un commentaire
struct CommentRow: View {
    let comment: Comment

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Avatar avec initiales
            Circle()
                .fill(Color.bubbleAccent.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay {
                    Text(comment.authorInitials)
                        .font(.bubbleCallout.weight(.semibold))
                        .foregroundStyle(Color.bubbleAccent)
                }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(comment.authorName)
                        .font(.bubbleCallout.weight(.semibold))
                        .foregroundStyle(Color.bubbleTextPrimary)

                    Text(comment.relativeTime)
                        .font(.bubbleCaption)
                        .foregroundStyle(Color.bubbleTextTertiary)
                }

                Text(comment.content)
                    .font(.bubbleBody)
                    .foregroundStyle(Color.bubbleTextPrimary)
            }
        }
    }
}

#Preview {
    PhotoCard(
        photo: Photo(
            id: UUID(),
            bubbleId: UUID(),
            storagePath: "test.jpg",
            thumbnailPath: "test_thumb.jpg",
            originalFilename: "test.jpg",
            uploadedByName: "Test User",
            createdAt: Date()
        )
    )
}
