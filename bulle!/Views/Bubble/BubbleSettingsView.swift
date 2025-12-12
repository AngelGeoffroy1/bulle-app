import SwiftUI

struct BubbleSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    let bubble: Bubble
    let onDelete: () -> Void

    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Nom", value: bubble.name)
                    if let description = bubble.description {
                        LabeledContent("Description", value: description)
                    }
                    LabeledContent("Créée le", value: bubble.createdAt.formatted(date: .long, time: .omitted))
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Supprimer la bulle", systemImage: "trash")
                    }
                } footer: {
                    Text("Cette action est irréversible. Toutes les photos seront supprimées définitivement.")
                        .font(.bubbleFootnote)
                }
            }
            .navigationTitle("Paramètres")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "Supprimer cette bulle ?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Supprimer", role: .destructive) {
                    onDelete()
                    dismiss()
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Toutes les photos et commentaires seront définitivement supprimés.")
            }
        }
    }
}
