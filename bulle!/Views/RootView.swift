import SwiftUI

struct RootView: View {
    @State private var authViewModel = AuthViewModel()
    @State private var deepLinkHandler = DeepLinkHandler()
    @State private var showDeepLinkedBubble = false
    @State private var deepLinkedBubbleId: UUID?
    
    // Nouveaux états pour la confirmation
    @State private var pendingBubbleToJoin: Bubble?
    @State private var isJoining = false

    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                MainTabView()
                    .environment(authViewModel)
            } else {
                SignInView()
                    .environment(authViewModel)
            }
        }
        .onOpenURL { url in
            print("📱 onOpenURL appelé avec: \(url)")
            deepLinkHandler.handle(url)
            handleDeepLink()
        }
        .onChange(of: deepLinkHandler.pendingBubbleToken) { _, token in
            print("🔄 Token changé: \(token ?? "nil")")
            if token != nil {
                handleDeepLink()
            }
        }
        .onChange(of: authViewModel.isAuthenticated) { _, isAuthenticated in
            print("🔐 Auth changé: \(isAuthenticated)")
            // Traiter le deep link en attente après connexion
            if isAuthenticated && deepLinkHandler.pendingBubbleToken != nil {
                handleDeepLink()
            }
        }
        // Pop-up de confirmation pour rejoindre la bulle
        .sheet(item: $pendingBubbleToJoin, onDismiss: {
            print("📤 Sheet de confirmation fermée")
            // Si l'utilisateur dismiss sans rejoindre, on nettoie
            if !showDeepLinkedBubble {
                deepLinkHandler.clearPendingLink()
            }
        }) { bubble in
            JoinBubbleConfirmationView(
                bubble: bubble,
                isJoining: $isJoining,
                onJoin: {
                    joinBubble(bubble)
                },
                onCancel: {
                    pendingBubbleToJoin = nil
                    deepLinkHandler.clearPendingLink()
                }
            )
            .presentationDetents([.height(520)])
            .presentationDragIndicator(.visible)
        }
        // Vue détails de la bulle après avoir rejoint
        .sheet(isPresented: $showDeepLinkedBubble) {
            if let bubbleId = deepLinkedBubbleId {
                NavigationStack {
                    BubbleDetailView(bubbleId: bubbleId)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Fermer") {
                                    showDeepLinkedBubble = false
                                    deepLinkedBubbleId = nil
                                    deepLinkHandler.clearPendingLink()
                                }
                            }
                        }
                }
            }
        }
    }

    private func handleDeepLink() {
        guard let token = deepLinkHandler.pendingBubbleToken else { 
            print("⏭️ handleDeepLink: pas de token en attente")
            return 
        }
        
        print("🎯 handleDeepLink: traitement du token \(token)")
        
        // Vérifier que l'utilisateur est connecté
        guard authViewModel.isAuthenticated else {
            print("⚠️ Utilisateur non connecté, le deep link sera traité après connexion")
            return
        }
        
        print("✅ Utilisateur connecté, recherche de la bulle...")

        Task {
            do {
                print("🔍 Recherche de la bulle avec le token: \(token)")
                let bubble = try await BubbleService.shared.fetchBubble(byShareToken: token)
                
                if let bubble = bubble {
                    print("✅ Bulle trouvée: \(bubble.name) (ID: \(bubble.id))")
                    
                    let isCreator = await BubbleService.shared.isCreator(of: bubble)
                    let isMember = await BubbleService.shared.isMember(of: bubble)
                    
                    print("👤 isCreator: \(isCreator), isMember: \(isMember)")
                    
                    await MainActor.run {
                        if isCreator {
                            // Le créateur accède directement à sa bulle
                            print("ℹ️ L'utilisateur est le créateur de cette bulle")
                            deepLinkedBubbleId = bubble.id
                            showDeepLinkedBubble = true
                            deepLinkHandler.clearPendingLink()
                        } else if isMember {
                            // Déjà membre, accès direct
                            print("ℹ️ L'utilisateur est déjà membre de cette bulle")
                            deepLinkedBubbleId = bubble.id
                            showDeepLinkedBubble = true
                            deepLinkHandler.clearPendingLink()
                        } else {
                            // Afficher la confirmation pour rejoindre
                            print("📋 Affichage de la confirmation pour rejoindre: \(bubble.name)")
                            pendingBubbleToJoin = bubble
                            print("📋 pendingBubbleToJoin défini à: \(String(describing: pendingBubbleToJoin?.name))")
                        }
                    }
                } else {
                    print("❌ Bulle non trouvée pour le token: \(token)")
                    await MainActor.run {
                        deepLinkHandler.clearPendingLink()
                    }
                }
            } catch {
                print("❌ Error handling deep link: \(error)")
                await MainActor.run {
                    deepLinkHandler.clearPendingLink()
                }
            }
        }
    }
    
    private func joinBubble(_ bubble: Bubble) {
        isJoining = true
        
        Task {
            do {
                try await BubbleService.shared.joinBubble(bubbleId: bubble.id)
                print("✅ Utilisateur ajouté comme membre de la bulle: \(bubble.name)")
                
                await MainActor.run {
                    isJoining = false
                    deepLinkedBubbleId = bubble.id
                    pendingBubbleToJoin = nil
                    
                    // Notifier que la bulle a été rejointe (pour rafraîchir SharedBubblesView)
                    SharedBubblesViewModel.notifyBubbleJoined()
                    
                    // Petit délai pour la transition
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showDeepLinkedBubble = true
                        deepLinkHandler.clearPendingLink()
                    }
                }
            } catch {
                print("❌ Erreur lors de l'ajout à la bulle: \(error)")
                await MainActor.run {
                    isJoining = false
                }
            }
        }
    }
}

// MARK: - Vue de confirmation pour rejoindre une bulle
struct JoinBubbleConfirmationView: View {
    let bubble: Bubble
    @Binding var isJoining: Bool
    let onJoin: () -> Void
    let onCancel: () -> Void
    
    @State private var coverImage: UIImage?
    @State private var isLoadingCover = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header avec image de couverture (style BubbleDetailView)
            ZStack(alignment: .bottomLeading) {
                // Image de couverture ou placeholder
                if let coverImage = coverImage {
                    Image(uiImage: coverImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                        .clipped()
                } else if isLoadingCover {
                    coverPlaceholder
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                        .overlay {
                            ProgressView()
                                .tint(.white)
                        }
                } else {
                    coverPlaceholder
                        .frame(height: 220)
                        .frame(maxWidth: .infinity)
                }
                
                // Gradient overlay pour la lisibilité
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.3),
                        Color.black.opacity(0.1),
                        Color.black.opacity(0.2),
                        Color.black.opacity(0.7)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 220)
                
                // Contenu du header (infos de la bulle) - aligné en bas à gauche
                VStack(alignment: .leading, spacing: 8) {
                    Text(bubble.name)
                        .font(.bubbleTitle)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                    
                    if let description = bubble.description, !description.isEmpty {
                        Text(description)
                            .font(.bubbleBody)
                            .foregroundStyle(.white.opacity(0.9))
                            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                            .lineLimit(2)
                    }
                    
                    // Date de création
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.bubbleCaption)
                        Text(bubble.createdAt, style: .date)
                            .font(.bubbleCaption)
                    }
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.top, 4)
                }
                .padding()
                .padding(.bottom, 8)
            }
            .frame(height: 220)
            
            // Section de confirmation
            VStack(spacing: 20) {
                // Titre de confirmation
                VStack(spacing: 8) {
                    Image(systemName: "person.badge.plus.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.bubbleAccent)
                    
                    Text("Rejoindre cette bulle ?")
                        .font(.bubbleTitle2)
                        .foregroundStyle(Color.bubbleTextPrimary)
                    
                    Text("Vous pourrez voir et ajouter des photos")
                        .font(.bubbleBody)
                        .foregroundStyle(Color.bubbleTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)
                
                Spacer()
                
                // Boutons d'action
                VStack(spacing: 12) {
                    Button {
                        onJoin()
                    } label: {
                        HStack(spacing: 8) {
                            if isJoining {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "person.badge.plus")
                            }
                            Text(isJoining ? "Rejoindre..." : "Rejoindre la bulle")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.bubbleAccent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isJoining)
                    
                    Button {
                        onCancel()
                    } label: {
                        Text("Annuler")
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.bubbleCardBackground)
                            .foregroundStyle(Color.bubbleTextSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isJoining)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
        }
        .background(Color.bubbleBackground)
        .task {
            // Charger l'image de couverture avec le cache
            if let coverPath = bubble.coverPhotoPath {
                isLoadingCover = true
                if let loadedImage = await ImageCacheService.shared.loadCoverImage(path: coverPath) {
                    await MainActor.run {
                        self.coverImage = loadedImage
                    }
                }
                isLoadingCover = false
            }
        }
    }
    
    private var coverPlaceholder: some View {
        LinearGradient(
            colors: [Color.bubbleAccent.opacity(0.6), Color.bubbleAccent],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 50))
                .foregroundStyle(.white.opacity(0.3))
        }
    }
}

#Preview {
    RootView()
}
