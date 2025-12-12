import Foundation
import Supabase

enum AuthError: LocalizedError {
    case invalidCredentials
    case emailAlreadyInUse
    case weakPassword
    case networkError
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Email ou mot de passe incorrect"
        case .emailAlreadyInUse:
            return "Cet email est déjà utilisé"
        case .weakPassword:
            return "Le mot de passe doit contenir au moins 6 caractères"
        case .networkError:
            return "Erreur de connexion. Vérifiez votre connexion internet."
        case .unknown(let message):
            return message
        }
    }
}

class AuthService {
    static let shared = AuthService()

    private let supabase = SupabaseManager.shared.client

    private init() {}

    // MARK: - Sign Up
    func signUp(email: String, password: String) async throws -> User {
        do {
            let response = try await supabase.auth.signUp(
                email: email,
                password: password
            )

            guard let session = response.session else {
                throw AuthError.unknown("Impossible de créer la session")
            }

            // Créer l'utilisateur dans la table users
            let user = User(
                id: session.user.id,
                email: email,
                createdAt: Date()
            )

            // Insérer dans la base de données
            try await supabase
                .from("users")
                .insert(user)
                .execute()

            return user

        } catch let error as AuthError {
            throw error
        } catch {
            if error.localizedDescription.contains("already registered") {
                throw AuthError.emailAlreadyInUse
            }
            throw AuthError.unknown(error.localizedDescription)
        }
    }

    // MARK: - Sign In
    func signIn(email: String, password: String) async throws -> User {
        do {
            let response = try await supabase.auth.signIn(
                email: email,
                password: password
            )

            // Récupérer l'utilisateur depuis la base de données
            let user: User = try await supabase
                .from("users")
                .select()
                .eq("id", value: response.user.id.uuidString)
                .single()
                .execute()
                .value

            return user

        } catch {
            if error.localizedDescription.contains("Invalid login credentials") {
                throw AuthError.invalidCredentials
            }
            throw AuthError.unknown(error.localizedDescription)
        }
    }

    // MARK: - Sign Out
    func signOut() async throws {
        try await supabase.auth.signOut()
    }

    // MARK: - Current User
    func getCurrentUser() async throws -> User? {
        guard let session = try await supabase.auth.session else {
            return nil
        }

        let user: User = try await supabase
            .from("users")
            .select()
            .eq("id", value: session.user.id.uuidString)
            .single()
            .execute()
            .value

        return user
    }

    // MARK: - Auth State Observer
    func observeAuthState(onChange: @escaping (User?) -> Void) {
        Task {
            for await state in await supabase.auth.authStateChanges {
                switch state {
                case .signedIn(let session):
                    // Récupérer l'utilisateur
                    if let user = try? await getCurrentUser() {
                        onChange(user)
                    }
                case .signedOut:
                    onChange(nil)
                default:
                    break
                }
            }
        }
    }

    // MARK: - Current Session
    var currentSession: Session? {
        get async {
            try? await supabase.auth.session
        }
    }

    // MARK: - User ID
    var currentUserID: UUID? {
        get async {
            try? await supabase.auth.session?.user.id
        }
    }
}
