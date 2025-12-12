import SwiftUI

struct CreateBubbleView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var description = ""
    @State private var isCreating = false
    @State private var errorMessage: String?

    var onBubbleCreated: (Bubble) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nom de la bulle", text: $name)
                        .font(.bubbleBody)

                    TextField("Description (optionnel)", text: $description, axis: .vertical)
                        .font(.bubbleBody)
                        .lineLimit(3...6)
                } header: {
                    Text("Informations")
                        .font(.bubbleCallout)
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Partage facile", systemImage: "link")
                        Text("Un lien unique sera généré pour partager votre bulle")
                            .font(.bubbleFootnote)
                            .foregroundStyle(Color.bubbleTextSecondary)

                        Label("Photos instantanées", systemImage: "photo.on.rectangle.angled")
                        Text("Tous les participants peuvent ajouter des photos")
                            .font(.bubbleFootnote)
                            .foregroundStyle(Color.bubbleTextSecondary)

                        Label("Réactions & Commentaires", systemImage: "heart.text.square")
                        Text("Interagissez avec les photos en temps réel")
                            .font(.bubbleFootnote)
                            .foregroundStyle(Color.bubbleTextSecondary)
                    }
                    .font(.bubbleCallout)
                } header: {
                    Text("À propos")
                        .font(.bubbleCallout)
                }

                if let error = errorMessage {
                    Section {
                        Text(error)
                            .font(.bubbleFootnote)
                            .foregroundStyle(Color.bubbleError)
                    }
                }
            }
            .navigationTitle("Nouvelle Bulle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        dismiss()
                    }
                    .font(.bubbleBody)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await createBubble()
                        }
                    } label: {
                        if isCreating {
                            ProgressView()
                        } else {
                            Text("Créer")
                                .font(.bubbleHeadline)
                        }
                    }
                    .disabled(name.isEmpty || isCreating)
                }
            }
        }
    }

    private func createBubble() async {
        isCreating = true
        errorMessage = nil

        do {
            let bubble = try await BubbleService.shared.createBubble(
                name: name,
                description: description.isEmpty ? nil : description
            )
            onBubbleCreated(bubble)
            dismiss()
        } catch {
            errorMessage = "Impossible de créer la bulle"
        }

        isCreating = false
    }
}

#Preview {
    CreateBubbleView { _ in }
}
