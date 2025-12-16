import SwiftUI

struct BubbleDetailView: View {
    let bubbleId: UUID
    @State private var viewModel: BubbleDetailViewModel
    @State private var showPhotoUpload = false
    @State private var showSettings = false
    @State private var showEditBubble = false
    @State private var showShareSheet = false
    @State private var coverImage: UIImage?
    @State private var isLoadingCover = false
    @State private var shouldRefreshAfterUpload = false
    @Environment(\.dismiss) private var dismiss

    init(bubbleId: UUID) {
        self.bubbleId = bubbleId
        _viewModel = State(initialValue: BubbleDetailViewModel())
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.bubble == nil {
                ProgressView()
            } else if let bubble = viewModel.bubble {
                ZStack(alignment: .bottomTrailing) {
                    // Contenu principal
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            // Header avec cover en arrière-plan
                            ZStack(alignment: .bottom) {
                                // Image de couverture qui s'étend sous la safe area
                                GeometryReader { geometry in
                                    let minY = geometry.frame(in: .global).minY
                                    let dynamicHeight = 320 + (minY > 0 ? minY : 0)
                                    
                                    ZStack {
                                        if let coverImage = coverImage {
                                            Image(uiImage: coverImage)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: geometry.size.width, height: dynamicHeight)
                                                .clipped()
                                        } else if isLoadingCover {
                                            Rectangle()
                                                .fill(Color.bubbleAccent.opacity(0.2))
                                                .frame(width: geometry.size.width, height: dynamicHeight)
                                                .overlay {
                                                    ProgressView()
                                                }
                                        } else {
                                            // Gradient par défaut si pas de cover
                                            Rectangle()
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
                                                .frame(width: geometry.size.width, height: dynamicHeight)
                                        }
                                        
                                        // Gradient overlay pour la lisibilité (à l'intérieur du GeometryReader)
                                        LinearGradient(
                                            colors: [
                                                Color.black.opacity(0.4),
                                                Color.black.opacity(0.1),
                                                Color.black.opacity(0.3),
                                                Color.black.opacity(0.7)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        .frame(width: geometry.size.width, height: dynamicHeight)
                                    }
                                    .offset(y: minY > 0 ? -minY : 0)
                                }
                                .frame(height: 320)
                                .clipped()

                                // Contenu du header (en bas)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(bubble.name)
                                        .font(.bubbleTitle)
                                        .foregroundStyle(.white)
                                        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)

                                    if let description = bubble.description {
                                        Text(description)
                                            .font(.bubbleBody)
                                            .foregroundStyle(.white.opacity(0.9))
                                            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                                    }

                                    // Bouton partager
                                    Button {
                                        showShareSheet = true
                                    } label: {
                                        Label("Partager la bulle", systemImage: "square.and.arrow.up")
                                            .font(.bubbleCallout)
                                            .foregroundStyle(.white)
                                            .padding(.vertical, 8)
                                            .padding(.horizontal, 16)
                                            .background(.ultraThinMaterial.opacity(0.6))
                                            .background(.white.opacity(0.1))
                                            .clipShape(Capsule())
                                    }
                                    .padding(.top, 4)

                                    // Statistiques
                                    HStack(spacing: 16) {
                                        // Date de création
                                        HStack(spacing: 4) {
                                            Image(systemName: "calendar")
                                                .font(.bubbleCaption)
                                            Text(bubble.createdAt, style: .date)
                                                .font(.bubbleCaption)
                                        }
                                        .foregroundStyle(.white.opacity(0.9))

                                        // Nombre de photos
                                        HStack(spacing: 4) {
                                            Image(systemName: "photo.stack")
                                                .font(.bubbleCaption)
                                            Text("\(viewModel.totalPhotoCount) photo\(viewModel.totalPhotoCount > 1 ? "s" : "")")
                                                .font(.bubbleCaption)
                                        }
                                        .foregroundStyle(.white.opacity(0.9))
                                    }
                                    .padding(.top, 8)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                                .padding(.bottom, 8)
                            }
                            .frame(height: 320)

                            Divider()

                            // Grille de photos
                            if viewModel.photos.isEmpty {
                                VStack(spacing: 16) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                        .font(.system(size: 50))
                                        .foregroundStyle(Color.bubbleTextTertiary)

                                    Text("Aucune photo")
                                        .font(.bubbleTitle3)
                                        .foregroundStyle(Color.bubbleTextPrimary)

                                    Text("Soyez le premier à ajouter des photos")
                                        .font(.bubbleBody)
                                        .foregroundStyle(Color.bubbleTextSecondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 60)
                            } else {
                                LazyVGrid(columns: [
                                    GridItem(.flexible(), spacing: 8),
                                    GridItem(.flexible(), spacing: 8)
                                ], spacing: 8) {
                                    ForEach(viewModel.photos) { photo in
                                        NavigationLink(value: photo) {
                                            PhotoCard(photo: photo)
                                        }
                                    }

                                    // Load more
                                    if viewModel.hasMorePhotos {
                                        Color.clear
                                            .frame(height: 200)
                                            .onAppear {
                                                Task {
                                                    await viewModel.loadMorePhotos()
                                                }
                                            }
                                    }
                                }
                                .padding(.horizontal, 8)
                            }
                        }
                    }
                    .refreshable {
                        // Utiliser une continuation pour attendre la fin du refresh
                        // sans être annulé par les changements de vue
                        await withCheckedContinuation { continuation in
                            Task.detached {
                                await viewModel.refresh()
                                continuation.resume()
                            }
                        }
                    }
                    .ignoresSafeArea(edges: .top)

                    // Bouton FAB pour ajouter des photos
                    Button {
                        showPhotoUpload = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(Color.bubbleAccent)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                    }
                    .padding(24)
                    
                    // Header avec boutons superposés sur l'image
                    VStack {
                        HStack {
                            // Bouton retour
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 36, height: 36)
                                    .background(.ultraThinMaterial.opacity(0.6))
                                    .background(.black.opacity(0.2))
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                            }
                            
                            Spacer()
                            
                            // Boutons d'action (édit et paramètres)
                            if viewModel.isCreator {
                                HStack(spacing: 12) {
                                    Button {
                                        showEditBubble = true
                                    } label: {
                                        Image(systemName: "pencil")
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .frame(width: 36, height: 36)
                                            .background(.ultraThinMaterial.opacity(0.6))
                                            .background(.black.opacity(0.2))
                                            .clipShape(Circle())
                                            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                                    }

                                    Button {
                                        showSettings = true
                                    } label: {
                                        Image(systemName: "ellipsis")
                                            .font(.body.weight(.semibold))
                                            .foregroundStyle(.white)
                                            .frame(width: 36, height: 36)
                                            .background(.ultraThinMaterial.opacity(0.6))
                                            .background(.black.opacity(0.2))
                                            .clipShape(Circle())
                                            .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        
                        Spacer()
                    }
                    .safeAreaInset(edge: .top) { Color.clear.frame(height: 0) }
                }
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 50))
                        .foregroundStyle(Color.bubbleError)

                    Text("Bulle introuvable")
                        .font(.bubbleTitle3)

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.bubbleBody)
                            .foregroundStyle(Color.bubbleTextSecondary)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(for: Photo.self) { photo in
            if let index = viewModel.photos.firstIndex(where: { $0.id == photo.id }) {
                PhotoDetailView(photos: viewModel.photos, initialIndex: index)
            } else {
                PhotoDetailView(photo: photo)
            }
        }
        .sheet(isPresented: $showPhotoUpload, onDismiss: {
            // Refresh après la fermeture complète de la sheet
            if shouldRefreshAfterUpload {
                shouldRefreshAfterUpload = false
                Task.detached {
                    // Petit délai pour s'assurer que la sheet est bien fermée
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    await viewModel.refresh()
                }
            }
        }) {
            PhotoUploadView(bubbleId: bubbleId, shouldRefreshOnDismiss: $shouldRefreshAfterUpload)
        }
        .sheet(isPresented: $showEditBubble) {
            if let bubble = viewModel.bubble {
                EditBubbleView(bubble: bubble) { updatedBubble in
                    Task {
                        await viewModel.refreshBubbleInfo()
                        await loadCoverImage()
                    }
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            BubbleSettingsView(
                bubble: viewModel.bubble!,
                onDelete: {
                    Task {
                        let success = await viewModel.deleteBubble()
                        if success {
                            dismiss()
                        }
                    }
                }
            )
        }
        .sheet(isPresented: $showShareSheet) {
            if let bubble = viewModel.bubble {
                ShareSheet(items: [bubble.shareText])
            }
        }
        .task {
            await viewModel.loadBubble(bubbleId: bubbleId)
        }
        .onChange(of: viewModel.bubble) { _, newBubble in
            if newBubble != nil {
                Task {
                    await loadCoverImage()
                }
            }
        }
        .onDisappear {
            viewModel.cleanup()
        }
    }

    private func loadCoverImage() async {
        guard let bubble = viewModel.bubble,
              let coverPhotoPath = bubble.coverPhotoPath else { return }

        isLoadingCover = true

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
                print("❌ Error loading cover image: \(error)")
            }
        }

        isLoadingCover = false
    }
}

// ShareSheet wrapper pour UIActivityViewController
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        BubbleDetailView(bubbleId: UUID())
    }
}
