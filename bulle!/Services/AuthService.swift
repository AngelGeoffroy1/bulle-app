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
            return "email déja utilisé"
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
    func signUp(firstName: String, lastName: String, email: String, password: String) async throws -> User {
        do {

            // Vérification préventive de l'email
            do {
                let existingUsers: [User] = try await supabase
                    .from("users")
                    .select()
                    .eq("email", value: email)
                    .execute()
                    .value

                if !existingUsers.isEmpty {
                    throw AuthError.emailAlreadyInUse
                }
            } catch let error as AuthError {
                throw error
            } catch {
                // Si erreur (ex: RLS, réseau), on continue vers auth.signUp qui fera sa propre vérification
                print("Email check warning: \(error)")
            }

            // Créer le compte dans Supabase Auth
            // Le trigger PostgreSQL créera automatiquement l'entrée dans la table users
            let response = try await supabase.auth.signUp(
                email: email,
                password: password
            )

            let userId = response.user.id

            // Attendre un petit peu pour que le trigger s'exécute
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5 secondes

            // Mettre à jour l'utilisateur avec firstName et lastName
            try await supabase
                .from("users")
                .update([
                    "first_name": firstName,
                    "last_name": lastName
                ])
                .eq("id", value: userId.uuidString)
                .execute()

            // Récupérer l'utilisateur depuis la base de données
            let user: User = try await supabase
                .from("users")
                .select()
                .eq("id", value: userId.uuidString)
                .single()
                .execute()
                .value

            return user

        } catch let error as AuthError {
            throw error
        } catch {
            if error.localizedDescription.contains("already registered") ||
               error.localizedDescription.contains("User already registered") {
                throw AuthError.emailAlreadyInUse
            }
            print("SignUp error: \(error)")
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
        let session = try await supabase.auth.session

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
            for await (event, _) in supabase.auth.authStateChanges {
                switch event {
                case .signedIn:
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
            try? await supabase.auth.session.user.id
        }
    }
}
