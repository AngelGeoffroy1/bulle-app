import SwiftUI

struct MainTabView: View {
    @Environment(AuthViewModel.self) private var authViewModel

    var body: some View {
        TabView {
            // Mes Bulles
            BubbleListView()
                .tabItem {
                    Label("Mes Bulles", systemImage: "bubble.left.fill")
                }

            // Bulles Partagées
            SharedBubblesView()
                .tabItem {
                    Label("Partagées", systemImage: "person.2.fill")
                }

            // Profil
            ProfileView()
                .tabItem {
                    Label("Profil", systemImage: "person.circle.fill")
                }
        }
        .tint(Color.bubbleAccent)
    }
}

#Preview {
    MainTabView()
        .environment(AuthViewModel())
}
