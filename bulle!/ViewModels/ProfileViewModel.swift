import Foundation
import SwiftUI

@Observable
class ProfileViewModel {
    var user: User?
    var isLoading: Bool = false
    var errorMessage: String?

    private let authService = AuthService.shared

    init() {
        Task {
            await loadUser()
        }
    }

    // MARK: - Load User
    @MainActor
    func loadUser() async {
        isLoading = true
        errorMessage = nil

        do {
            user = try await authService.getCurrentUser()
        } catch {
            errorMessage = "Impossible de charger le profil"
            print("Error loading user profile: \(error)")
        }

        isLoading = false
    }

    // MARK: - Refresh
    @MainActor
    func refresh() async {
        await loadUser()
    }

    // MARK: - Get Formatted Join Date
    var formattedJoinDate: String {
        guard let user = user else { return "" }
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter.string(from: user.createdAt)
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}
