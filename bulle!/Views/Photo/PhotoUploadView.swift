import SwiftUI
import PhotosUI

struct PhotoUploadView: View {
    let bubbleId: UUID
    @Binding var shouldRefreshOnDismiss: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = PhotoUploadViewModel()
    @State private var uploaderName = UserDefaults.standard.string(forKey: "com.bulle.userName") ?? ""
    @State private var showNamePrompt = false
    @State private var showImagePicker = false
    @State private var selectedImages: [UIImage] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Liste des photos sélectionnées
                if viewModel.loadedImages.isEmpty {
                    VStack(spacing: 24) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.bubbleAccent)

                        Text("Sélectionnez des photos")
                            .font(.bubbleTitle3)
                            .foregroundStyle(Color.bubbleTextPrimary)

                        Text("Jusqu'à 20 photos à la fois")
                            .font(.bubbleBody)
                            .foregroundStyle(Color.bubbleTextSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        // Ouvrir le picker automatiquement au premier affichage
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            showImagePicker = true
                        }
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 8) {
                            ForEach(Array(viewModel.loadedImages.enumerated()), id: \.offset) { index, image in
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 110, height: 110)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .padding()
                    }

                    // Progress bar
                    if viewModel.isUploading {
                        VStack(spacing: 8) {
                            ProgressView(value: viewModel.uploadProgress)
                                .tint(Color.bubbleAccent)

                            Text("\(viewModel.successCount) / \(viewModel.loadedImages.count) photos uploadées")
                                .font(.bubbleCaption)
                                .foregroundStyle(Color.bubbleTextSecondary)
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Ajouter des photos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        dismiss()
                    }
                    .disabled(viewModel.isUploading)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        print("🖱️ Bouton photo appuyé")
                        showImagePicker = true
                    } label: {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.title3)
                    }
                    .disabled(viewModel.isUploading)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        if uploaderName.isEmpty {
                            showNamePrompt = true
                        } else {
                            uploadPhotos()
                        }
                    } label: {
                        if viewModel.isUploading {
                            ProgressView()
                        } else {
                            Text("Envoyer")
                                .font(.bubbleHeadline)
                        }
                    }
                    .disabled(viewModel.loadedImages.isEmpty || viewModel.isUploading)
                }
            }
            .alert("Votre nom", isPresented: $showNamePrompt) {
                TextField("Nom", text: $uploaderName)
                Button("Annuler", role: .cancel) {}
                Button("Continuer") {
                    UserDefaults.standard.set(uploaderName, forKey: "com.bulle.userName")
                    uploadPhotos()
                }
            } message: {
                Text("Entrez votre nom pour que les autres sachent qui a ajouté ces photos (optionnel)")
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(images: $selectedImages)
                    .ignoresSafeArea()
            }
            .onChange(of: selectedImages) { oldValue, newValue in
                print("📸 Images reçues du picker: \(newValue.count)")
                viewModel.loadedImages = newValue
            }
        }
    }

    private func uploadPhotos() {
        Task {
            await viewModel.uploadPhotos(
                to: bubbleId,
                uploaderName: uploaderName.isEmpty ? nil : uploaderName
            )

            // Marquer qu'un refresh est nécessaire si des photos ont été uploadées
            if viewModel.successCount > 0 {
                shouldRefreshOnDismiss = true
            }

            // Fermer après l'upload (succès ou échec)
            print("🔚 Upload terminé - Fermeture de la vue")
            dismiss()
        }
    }
}

#Preview {
    PhotoUploadView(bubbleId: UUID(), shouldRefreshOnDismiss: .constant(false))
}
