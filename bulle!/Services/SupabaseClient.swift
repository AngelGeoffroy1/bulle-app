import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        // Supabase project configuration - using Secrets for secure key storage
        let supabaseURL = URL(string: Secrets.supabaseURL)!
        let supabaseKey = Secrets.supabaseAnonKey

        client = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: supabaseKey
        )
    }
}
