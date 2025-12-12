import SwiftUI

struct BubbleDetailView: View {
    let bubbleId: UUID
    @State private var viewModel: BubbleDetailViewModel
    @State private var showPhotoUpload = false
    @State private var showSettings = false
    @State private var showShareSheet = false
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
                            // Header
                            VStack(alignment: .leading, spacing: 8) {
                                Text(bubble.name)
                                    .font(.bubbleTitle)
                                    .foregroundStyle(Color.bubbleTextPrimary)

                                if let description = bubble.description {
                                    Text(description)
                                        .font(.bubbleBody)
                                        .foregroundStyle(Color.bubbleTextSecondary)
                                }

                                // Bouton partager
                                Button {
                                    showShareSheet = true
                                } label: {
                                    Label("Partager la bulle", systemImage: "square.and.arrow.up")
                                        .font(.bubbleCallout)
                                        .foregroundStyle(Color.bubbleAccent)
                                        .padding(.vertical, 8)
                                        .padding(.horizontal, 16)
                                        .background(Color.bubbleAccent.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                                .padding(.top, 4)
                            }
                            .padding()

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
                                    GridItem(.flexible()),
                                    GridItem(.flexible()),
                                    GridItem(.flexible())
                                ], spacing: 2) {
                                    ForEach(viewModel.photos) { photo in
                                        NavigationLink(value: photo) {
                                            PhotoCard(photo: photo)
                                        }
                                    }

                                    // Load more
                                    if viewModel.hasMorePhotos {
                                        Color.clear
                                            .frame(height: 120)
                                            .onAppear {
                                                Task {
                                                    await viewModel.loadMorePhotos()
                                                }
                                            }
                                    }
                                }
                            }
                        }
                    }
                    .refreshable {
                        await viewModel.refresh()
                    }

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
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.isCreator {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .navigationDestination(for: Photo.self) { photo in
            PhotoDetailView(photo: photo)
        }
        .sheet(isPresented: $showPhotoUpload) {
            PhotoUploadView(bubbleId: bubbleId)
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
        .onDisappear {
            viewModel.cleanup()
        }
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
