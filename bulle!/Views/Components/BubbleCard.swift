import SwiftUI
import Supabase

struct BubbleCard: View {
    let bubble: Bubble
    @State private var coverImage: UIImage?
    @State private var isLoadingCover = false
    @State private var photoCount: Int = 0
    @State private var memberCount: Int = 0
    @State private var showShareSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Image de couverture ou placeholder
            Group {
                if let coverImage = coverImage {
                    Image(uiImage: coverImage)
                        .resizable()
                        .scaledToFill()
                } else if isLoadingCover {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.bubbleCardBackground)
                        .overlay {
                            ProgressView()
                        }
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.bubbleAccent.opacity(0.6),
                                    Color.bubbleAccent.opacity(0.3)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay {
                            Image(systemName: "photo.stack")
                                .font(.system(size: 40))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                }
            }
            .frame(height: 140)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .clipped()

            // Nom de la bulle avec bouton de partage
            HStack(alignment: .center) {
                Text(bubble.name)
                    .font(.bubbleHeadline)
                    .foregroundStyle(Color.bubbleTextPrimary)
                    .lineLimit(1)

                Spacer()

                // Bouton de partage
                Button {
                    showShareSheet = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.subheadline)
                        .foregroundStyle(Color.bubbleAccent)
                }
                .buttonStyle(.plain)
            }

            // Description (si présente)
            if let description = bubble.description, !description.isEmpty {
                Text(description)
                    .font(.bubbleFootnote)
                    .foregroundStyle(Color.bubbleTextSecondary)
                    .lineLimit(1)
            }

            // Barre du bas avec infos
            HStack(spacing: 8) {
                // Date de création
                Text(bubble.createdAt, style: .relative)
                    .font(.bubbleCaption)
                    .foregroundStyle(Color.bubbleTextTertiary)

                // Séparateur
                Text("•")
                    .font(.bubbleCaption)
                    .foregroundStyle(Color.bubbleTextTertiary)

                // Nombre de photos
                Label("\(photoCount)", systemImage: "photo.stack")
                    .font(.bubbleCaption)
                    .foregroundStyle(Color.bubbleTextSecondary)

                Spacer()

                // Nombre de membres
                Label("\(memberCount)", systemImage: "person.2.fill")
                    .font(.bubbleCaption)
                    .foregroundStyle(Color.bubbleTextSecondary)
            }
        }
        .frame(width: 240)
        .padding()
        .background(Color.bubbleCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
        .task {
            await loadCoverImage()
            await loadPhotoCount()
            await loadMemberCount()
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [bubble.shareText])
        }
    }

    private func loadCoverImage() async {
        guard let coverPhotoPath = bubble.coverPhotoPath else { return }

        isLoadingCover = true

        // Utiliser le cache d'images
        if let loadedImage = await ImageCacheService.shared.loadCoverImage(path: coverPhotoPath) {
            await MainActor.run {
                self.coverImage = loadedImage
            }
        }

        isLoadingCover = false
    }

    private func loadPhotoCount() async {
        do {
            // Compter le nombre de photos dans cette bulle
            let response: [Photo] = try await SupabaseManager.shared.client
                .from("photos")
                .select()
                .eq("bubble_id", value: bubble.id.uuidString)
                .execute()
                .value

            await MainActor.run {
                self.photoCount = response.count
            }
        } catch {
            print("Error loading photo count: \(error)")
        }
    }

    private func loadMemberCount() async {
        do {
            // Compter le nombre de membres dans cette bulle (créateur + membres)
            struct BubbleMember: Decodable {
                let id: UUID
            }

            let response: [BubbleMember] = try await SupabaseManager.shared.client
                .from("bubble_members")
                .select()
                .eq("bubble_id", value: bubble.id.uuidString)
                .execute()
                .value

            await MainActor.run {
                // +1 pour le créateur
                self.memberCount = response.count + 1
            }
        } catch {
            print("Error loading member count: \(error)")
            // En cas d'erreur, au moins le créateur
            await MainActor.run {
                self.memberCount = 1
            }
        }
    }
}

#Preview {
    BubbleCard(
        bubble: Bubble(
            id: UUID(),
            name: "Mariage Sophie & Thomas",
            description: "Photos du grand jour",
            creatorId: UUID(),
            shareToken: "abc123",
            createdAt: Date(),
            isDeleted: false,
            coverPhotoPath: nil
        )
    )
    .padding()
}
