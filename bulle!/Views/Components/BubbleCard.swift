import SwiftUI

struct BubbleCard: View {
    let bubble: Bubble

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Image placeholder ou mosaïque de photos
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
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: "photo.stack")
                        .font(.system(size: 40))
                        .foregroundStyle(.white.opacity(0.8))
                }

            // Nom de la bulle
            Text(bubble.name)
                .font(.bubbleHeadline)
                .foregroundStyle(Color.bubbleTextPrimary)
                .lineLimit(2)

            // Description (si présente)
            if let description = bubble.description, !description.isEmpty {
                Text(description)
                    .font(.bubbleFootnote)
                    .foregroundStyle(Color.bubbleTextSecondary)
                    .lineLimit(2)
            }

            // Date de création
            Text(bubble.createdAt, style: .relative)
                .font(.bubbleCaption)
                .foregroundStyle(Color.bubbleTextTertiary)
        }
        .padding()
        .background(Color.bubbleCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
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
            isDeleted: false
        )
    )
    .padding()
}
