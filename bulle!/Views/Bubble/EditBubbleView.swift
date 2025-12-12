import SwiftUI
import PhotosUI

struct EditBubbleView: View {
    @Environment(\.dismiss) private var dismiss
    let bubble: Bubble
    var onBubbleUpdated: (Bubble) -> Void

    @State private var name: String
    @State private var description: String
    @State private var isUpdating = false
    @State private var errorMessage: String?
    @State private var showImagePicker = false
    @State private var coverImage: UIImage?
    @State private var hasChangedCover = false
    @State private var isLoadingCurrentCover = false

    init(bubble: Bubble, onBubbleUpdated: @escaping (Bubble) -> Void) {
        self.bubble = bubble
        self.onBubbleUpdated = onBubbleUpdated
        _name = State(initialValue: bubble.name)
        _description = State(initialValue: bubble.description ?? "")
    }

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
                                        self.hasChangedCover = true
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(.white)
                                            .background(Circle().fill(.black.opacity(0.6)))
                                    }
                                    .padding(8)
                                }
                        } else if isLoadingCurrentCover {
                            VStack {
                                ProgressView()
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 150)
                            .background(Color.bubbleAccent.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Color.bubbleAccent)

                                Text(hasChangedCover ? "Ajouter une photo de couverture" : "Modifier la photo de couverture")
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
                    Text("Photo de couverture")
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
            .navigationTitle("Modifier la bulle")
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
                            await updateBubble()
                        }
                    } label: {
                        if isUpdating {
                            ProgressView()
                        } else {
                            Text("Enregistrer")
                                .font(.bubbleHeadline)
                        }
                    }
                    .disabled(name.isEmpty || isUpdating)
                }
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePickerWithCallback(
                    image: $coverImage,
                    onImageSelected: {
                        // Cette callback se déclenche SEULEMENT quand une image est sélectionnée
                        hasChangedCover = true
                        print("🔄 Cover modifiée - nouvelle image sélectionnée")
                    }
                )
                .ignoresSafeArea()
            }
            .task {
                await loadCurrentCoverImage()
            }
        }
    }

    private func loadCurrentCoverImage() async {
        guard let coverPhotoPath = bubble.coverPhotoPath else { return }

        isLoadingCurrentCover = true

        if let url = await StorageService.shared.getPublicURL(
            bucket: Constants.Storage.coversBucket,
            path: coverPhotoPath
        ) {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let loadedImage = UIImage(data: data) {
                    await MainActor.run {
                        self.coverImage = loadedImage
                    }
                }
            } catch {
                print("❌ Error loading current cover image: \(error)")
            }
        }

        isLoadingCurrentCover = false
    }

    private func updateBubble() async {
        isUpdating = true
        errorMessage = nil

        print("📝 Début de la modification de la bulle")
        print("   - hasChangedCover: \(hasChangedCover)")
        print("   - coverImage is nil: \(coverImage == nil)")
        print("   - Name: \(name)")

        do {
            let updatedBubble = try await BubbleService.shared.updateBubble(
                id: bubble.id,
                name: name,
                description: description.isEmpty ? nil : description,
                coverImage: hasChangedCover ? coverImage : nil,
                updateCover: hasChangedCover
            )
            print("✅ Bulle mise à jour avec succès!")
            print("   - Nouvelle cover_photo_path: \(updatedBubble.coverPhotoPath ?? "nil")")
            onBubbleUpdated(updatedBubble)
            dismiss()
        } catch {
            print("❌ Erreur modification bulle: \(error)")
            print("❌ Description: \(error.localizedDescription)")
            errorMessage = "Impossible de modifier la bulle: \(error.localizedDescription)"
        }

        isUpdating = false
    }
}

// Image picker avec callback pour détecter la sélection
struct ImagePickerWithCallback: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    var onImageSelected: () -> Void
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
        let parent: ImagePickerWithCallback

        init(_ parent: ImagePickerWithCallback) {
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
                            // Appeler la callback APRÈS avoir mis à jour l'image
                            self?.parent.onImageSelected()
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    EditBubbleView(
        bubble: Bubble(
            id: UUID(),
            name: "Test Bulle",
            description: "Description test",
            creatorId: UUID(),
            shareToken: "abc123",
            createdAt: Date(),
            isDeleted: false,
            coverPhotoPath: nil
        ),
        onBubbleUpdated: { _ in }
    )
}
