import Foundation
import SwiftUI

@Observable
class AuthViewModel {
    var currentUser: User?
    var isAuthenticated: Bool = false
    var isLoading: Bool = false
    var errorMessage: String?

    private let authService = AuthService.shared

    init() {
        // Vérifier si une session existe au lancement
        Task {
            await checkCurrentSession()
            observeAuthState()
        }
    }

    // MARK: - Check Current Session
    @MainActor
    func checkCurrentSession() async {
        do {
            currentUser = try await authService.getCurrentUser()
            isAuthenticated = currentUser != nil
        } catch {
            isAuthenticated = false
            currentUser = nil
        }
    }

    // MARK: - Sign In
    @MainActor
    func signIn(email: String, password: String) async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Veuillez remplir tous les champs"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            currentUser = try await authService.signIn(email: email, password: password)
            isAuthenticated = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Sign Up
    @MainActor
    func signUp(firstName: String, lastName: String, email: String, password: String, confirmPassword: String) async {
        guard !firstName.isEmpty, !lastName.isEmpty, !email.isEmpty, !password.isEmpty, !confirmPassword.isEmpty else {
            errorMessage = "Veuillez remplir tous les champs"
            return
        }

        guard password == confirmPassword else {
            errorMessage = "Les mots de passe ne correspondent pas"
            return
        }

        guard password.count >= 6 else {
            errorMessage = "Le mot de passe doit contenir au moins 6 caractères"
            return
        }

        guard email.contains("@") else {
            errorMessage = "Adresse email invalide"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            currentUser = try await authService.signUp(firstName: firstName, lastName: lastName, email: email, password: password)
            isAuthenticated = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Sign Out
    @MainActor
    func signOut() async {
        isLoading = true

        do {
            try await authService.signOut()
            currentUser = nil
            isAuthenticated = false
        } catch {
            errorMessage = "Erreur lors de la déconnexion"
        }

        isLoading = false
    }

    // MARK: - Observe Auth State
    private func observeAuthState() {
        authService.observeAuthState { [weak self] user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }
    }

    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}
