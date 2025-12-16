import SwiftUI

struct PhotoDetailView: View {
    let photos: [Photo]
    @State private var currentIndex: Int
    @State private var loadedImages: [UUID: UIImage] = [:]
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var showReactions = false
    
    private var currentPhoto: Photo {
        photos[currentIndex]
    }
    
    init(photos: [Photo], initialIndex: Int) {
        self.photos = photos
        _currentIndex = State(initialValue: initialIndex)
    }
    
    // Convenience init for single photo (backward compatibility)
    init(photo: Photo) {
        self.photos = [photo]
        _currentIndex = State(initialValue: 0)
    }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // TabView pour le swipe horizontal
                TabView(selection: $currentIndex) {
                    ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                        PhotoPageView(
                            photo: photo,
                            loadedImage: loadedImages[photo.id],
                            scale: index == currentIndex ? $scale : .constant(1.0),
                            lastScale: index == currentIndex ? $lastScale : .constant(1.0)
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
                .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .automatic))
                
                Spacer()
                    .frame(height: 40)
                
                // Bouton "Afficher les réactions" centré en bas
                Button {
                    showReactions = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "face.smiling")
                            .font(.subheadline)
                        Text("Afficher les réactions")
                            .font(.bubbleFootnote)
                    }
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.1))
                    )
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .sheet(isPresented: $showReactions) {
            ReactionPickerView(photo: currentPhoto) { _ in
                // Fermer automatiquement la sheet après l'ajout
                showReactions = false
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task {
            await loadAllImages()
        }
        .onChange(of: currentIndex) { _, _ in
            // Reset zoom when changing photos
            withAnimation(.spring(response: 0.3)) {
                scale = 1.0
                lastScale = 1.0
            }
        }
    }

    private func loadAllImages() async {
        for photo in photos {
            if let url = await PhotoService.shared.getPhotoURL(storagePath: photo.storagePath) {
                do {
                    let (data, _) = try await URLSession.shared.data(from: url)
                    if let loadedImage = UIImage(data: data) {
                        await MainActor.run {
                            loadedImages[photo.id] = loadedImage
                        }
                    }
                } catch {
                    print("Error loading image: \(error)")
                }
            }
        }
    }
}

// Vue individuelle pour chaque photo dans le TabView
struct PhotoPageView: View {
    let photo: Photo
    let loadedImage: UIImage?
    @Binding var scale: CGFloat
    @Binding var lastScale: CGFloat
    
    var body: some View {
        Group {
            if let image = loadedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .scaleEffect(scale)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                scale = lastScale * value
                            }
                            .onEnded { _ in
                                lastScale = scale
                                // Reset si trop petit
                                if scale < 1 {
                                    withAnimation(.spring(response: 0.3)) {
                                        scale = 1
                                        lastScale = 1
                                    }
                                }
                                // Limiter le zoom
                                if scale > 5 {
                                    withAnimation(.spring(response: 0.3)) {
                                        scale = 5
                                        lastScale = 5
                                    }
                                }
                            }
                    )
                    .gesture(
                        TapGesture(count: 2)
                            .onEnded {
                                withAnimation(.spring(response: 0.3)) {
                                    if scale > 1 {
                                        scale = 1
                                        lastScale = 1
                                    } else {
                                        scale = 2
                                        lastScale = 2
                                    }
                                }
                            }
                    )
                    .padding(.horizontal, 8)
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.1))
                    .aspectRatio(3/4, contentMode: .fit)
                    .overlay {
                        ProgressView()
                            .tint(.white)
                    }
                    .padding(.horizontal, 8)
            }
        }
    }
}

// Bouton de réaction
struct ReactionButton: View {
    let emoji: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(emoji)
                    .font(.title3)
                if count > 0 {
                    Text("\(count)")
                        .font(.bubbleFootnote)
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                isSelected
                    ? Color.bubbleAccent
                    : Color.white.opacity(0.2)
            )
            .clipShape(Capsule())
        }
        .scaleEffect(isSelected ? 1.1 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
    }
}

#Preview {
    NavigationStack {
        PhotoDetailView(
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
}
