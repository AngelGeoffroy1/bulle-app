import SwiftUI

struct RootView: View {
    @State private var authViewModel = AuthViewModel()
    @State private var deepLinkHandler = DeepLinkHandler()
    @State private var showDeepLinkedBubble = false
    @State private var deepLinkedBubbleId: UUID?

    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                BubbleListView()
                    .environment(authViewModel)
            } else {
                SignInView()
                    .environment(authViewModel)
            }
        }
        .onOpenURL { url in
            deepLinkHandler.handle(url)
            handleDeepLink()
        }
        .onChange(of: deepLinkHandler.pendingBubbleToken) { _, token in
            if token != nil {
                handleDeepLink()
            }
        }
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
        guard let token = deepLinkHandler.pendingBubbleToken else { return }

        Task {
            do {
                let bubble = try await BubbleService.shared.fetchBubble(byShareToken: token)
                if let bubble = bubble {
                    await MainActor.run {
                        deepLinkedBubbleId = bubble.id
                        showDeepLinkedBubble = true
                        deepLinkHandler.clearPendingLink()
                    }
                }
            } catch {
                print("Error fetching bubble from deep link: \(error)")
                deepLinkHandler.clearPendingLink()
            }
        }
    }
}

#Preview {
    RootView()
}
