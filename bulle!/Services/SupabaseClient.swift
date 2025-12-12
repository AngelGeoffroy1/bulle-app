import Foundation
import Supabase

class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        // Supabase project configuration
        let supabaseURL = URL(string: "https://rcxitqbouejptnffsebd.supabase.co")!
        let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJjeGl0cWJvdWVqcHRuZmZzZWJkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU1NDMzNTksImV4cCI6MjA4MTExOTM1OX0.1EFYV3bZFMvzBraZT1FfMZeGbL9MAG_RnNR53fc4g0M"

        client = SupabaseClient(
            supabaseURL: supabaseURL,
            supabaseKey: supabaseKey,
            options: SupabaseClientOptions(
                db: SupabaseClientOptions.DatabaseOptions(
                    schema: "public"
                ),
                auth: SupabaseClientOptions.AuthOptions(
                    autoRefreshToken: true,
                    persistSession: true,
                    detectSessionInUrl: false
                ),
                global: SupabaseClientOptions.GlobalOptions(
                    headers: [
                        "X-Client-Info": "bulle-ios/1.0.0"
                    ]
                )
            )
        )
    }
}
