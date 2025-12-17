import Foundation
import Supabase

// MARK: - Error Types

/// Errors that can occur during authentication operations.
enum AuthError: LocalizedError {
    /// The email or password provided is incorrect.
    case invalidCredentials
    /// The email address is already registered.
    case emailAlreadyInUse
    /// The password does not meet minimum requirements.
    case weakPassword
    /// A network error occurred.
    case networkError
    /// An unknown error with an associated message.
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

// MARK: - Protocol

/// Protocol defining authentication service capabilities.
protocol AuthServiceProtocol {
    func signUp(firstName: String, lastName: String, email: String, password: String) async throws -> User
    func signIn(email: String, password: String) async throws -> User
    func signOut() async throws
    func getCurrentUser() async throws -> User?
    var currentUserID: UUID? { get async }
}

// MARK: - AuthService

/// Service responsible for user authentication operations using Supabase Auth.
/// Handles sign up, sign in, sign out, and session management.
class AuthService: AuthServiceProtocol {
    
    // MARK: - Singleton
    
    static let shared = AuthService()

    // MARK: - Properties
    
    private let supabase = SupabaseManager.shared.client

    // MARK: - Initialization
    
    private init() {}

    // MARK: - Sign Up
    
    /// Creates a new user account with the provided credentials.
    /// - Parameters:
    ///   - firstName: User's first name
    ///   - lastName: User's last name
    ///   - email: User's email address
    ///   - password: User's password (minimum 6 characters)
    /// - Returns: The newly created User object
    /// - Throws: `AuthError` if registration fails
    func signUp(firstName: String, lastName: String, email: String, password: String) async throws -> User {
        do {
            // Verify email is not already in use
            try await verifyEmailAvailable(email)

            // Create account in Supabase Auth
            // PostgreSQL trigger will automatically create entry in users table
            let response = try await supabase.auth.signUp(
                email: email,
                password: password
            )

            let userId = response.user.id

            // Wait for trigger to execute
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds

            // Update user with firstName and lastName
            try await supabase
                .from("users")
                .update([
                    "first_name": firstName,
                    "last_name": lastName
                ])
                .eq("id", value: userId.uuidString)
                .execute()

            // Fetch and return the user from database
            return try await fetchUser(byId: userId)

        } catch let error as AuthError {
            throw error
        } catch {
            throw mapToAuthError(error)
        }
    }

    // MARK: - Sign In
    
    /// Authenticates a user with email and password.
    /// - Parameters:
    ///   - email: User's email address
    ///   - password: User's password
    /// - Returns: The authenticated User object
    /// - Throws: `AuthError` if authentication fails
    func signIn(email: String, password: String) async throws -> User {
        do {
            let response = try await supabase.auth.signIn(
                email: email,
                password: password
            )

            return try await fetchUser(byId: response.user.id)

        } catch {
            if error.localizedDescription.contains("Invalid login credentials") {
                throw AuthError.invalidCredentials
            }
            throw AuthError.unknown(error.localizedDescription)
        }
    }

    // MARK: - Sign Out
    
    /// Signs out the current user.
    /// - Throws: Error if sign out fails
    func signOut() async throws {
        try await supabase.auth.signOut()
    }

    // MARK: - Current User
    
    /// Retrieves the currently authenticated user.
    /// - Returns: The current User, or nil if not authenticated
    /// - Throws: Error if fetching user fails
    func getCurrentUser() async throws -> User? {
        let session = try await supabase.auth.session
        return try await fetchUser(byId: session.user.id)
    }

    // MARK: - Auth State Observer
    
    /// Observes authentication state changes.
    /// - Parameter onChange: Callback triggered when auth state changes
    func observeAuthState(onChange: @escaping (User?) -> Void) {
        Task {
            for await (event, _) in supabase.auth.authStateChanges {
                switch event {
                case .signedIn:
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

    // MARK: - Session Properties
    
    /// The current authentication session, if available.
    var currentSession: Session? {
        get async {
            try? await supabase.auth.session
        }
    }

    /// The current user's ID, if authenticated.
    var currentUserID: UUID? {
        get async {
            try? await supabase.auth.session.user.id
        }
    }
    
    // MARK: - Private Helpers
    
    /// Fetches a user from the database by ID.
    private func fetchUser(byId userId: UUID) async throws -> User {
        try await supabase
            .from("users")
            .select()
            .eq("id", value: userId.uuidString)
            .single()
            .execute()
            .value
    }
    
    /// Verifies that an email is not already in use.
    private func verifyEmailAvailable(_ email: String) async throws {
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
            // If error (e.g., RLS, network), continue to auth.signUp which will do its own verification
            print("⚠️ Email check warning: \(error)")
        }
    }
    
    /// Maps generic errors to AuthError types.
    private func mapToAuthError(_ error: Error) -> AuthError {
        let description = error.localizedDescription
        if description.contains("already registered") || description.contains("User already registered") {
            return .emailAlreadyInUse
        }
        print("❌ SignUp error: \(error)")
        return .unknown(description)
    }
}

