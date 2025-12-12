import SwiftUI
import PhotosUI

struct CreateBubbleView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var description = ""
    @State private var isCreating = false
    @State private var errorMessage: String?
    @State private var showImagePicker = false
    @State private var coverImage: UIImage?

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
                    Button {
                        showImagePicker = true
                    } label: {
                        if let coverImage = coverImage {
                            Image(uiImage: coverImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(alignment: .topTrailing) {
                                    Button {
                                        self.coverImage = nil
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(.white)
                                            .background(Circle().fill(.black.opacity(0.6)))
                                    }
                                    .padding(8)
                                }
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Color.bubbleAccent)

                                Text("Ajouter une photo de couverture")
                                    .font(.bubbleBody)
                                    .foregroundStyle(Color.bubbleAccent)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 150)
                            .background(Color.bubbleAccent.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Photo de couverture (optionnel)")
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
            .sheet(isPresented: $showImagePicker) {
                SingleImagePicker(image: $coverImage)
                    .ignoresSafeArea()
            }
        }
    }

    private func createBubble() async {
        isCreating = true
        errorMessage = nil

        do {
            let bubble = try await BubbleService.shared.createBubble(
                name: name,
                description: description.isEmpty ? nil : description,
                coverImage: coverImage
            )
            onBubbleCreated(bubble)
            dismiss()
        } catch {
            print("❌ Erreur création bulle: \(error)")
            print("❌ Description: \(error.localizedDescription)")
            errorMessage = "Impossible de créer la bulle: \(error.localizedDescription)"
        }

        isCreating = false
    }
}

// Vue pour sélectionner une seule image
struct SingleImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 1
        configuration.preferredAssetRepresentationMode = .current

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: SingleImagePicker

        init(_ parent: SingleImagePicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()

            guard let result = results.first else { return }

            if result.itemProvider.canLoadObject(ofClass: UIImage.self) {
                result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] (object, error) in
                    if let image = object as? UIImage {
                        DispatchQueue.main.async {
                            self?.parent.image = image
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    CreateBubbleView { _ in }
}
