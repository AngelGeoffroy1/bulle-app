import SwiftUI
import PhotosUI

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var images: [UIImage]
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = 20
        configuration.preferredAssetRepresentationMode = .current

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator

        print("✅ PHPickerViewController créé")

        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {
        // Pas de mise à jour nécessaire
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            print("📸 Picker terminé avec \(results.count) résultats")

            parent.dismiss()

            guard !results.isEmpty else {
                print("⚠️ Aucune photo sélectionnée")
                return
            }

            // Charger les images de manière asynchrone
            Task {
                var loadedImages: [UIImage] = []

                for result in results {
                    if result.itemProvider.canLoadObject(ofClass: UIImage.self) {
                        await withCheckedContinuation { continuation in
                            result.itemProvider.loadObject(ofClass: UIImage.self) { (object, error) in
                                if let error = error {
                                    print("❌ Erreur chargement image: \(error)")
                                } else if let image = object as? UIImage {
                                    loadedImages.append(image)
                                    print("✅ Image chargée")
                                }
                                continuation.resume()
                            }
                        }
                    }
                }

                await MainActor.run {
                    parent.images = loadedImages
                    print("✅ \(loadedImages.count) images chargées au total")
                }
            }
        }
    }
}
