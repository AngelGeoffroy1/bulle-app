import Foundation

// MARK: - Constants

/// Application-wide constants organized by domain.
enum Constants {
    
    // MARK: - Supabase Configuration
    
    /// Supabase backend configuration.
    /// Contains project URL and anonymous API key for client initialization.
    enum Supabase {
        /// Base URL for the Supabase project
        static let projectURL = "https://rcxitqbouejptnffsebd.supabase.co"
        
        /// Anonymous API key for unauthenticated requests
        static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJjeGl0cWJvdWVqcHRuZmZzZWJkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU1NDMzNTksImV4cCI6MjA4MTExOTM1OX0.1EFYV3bZFMvzBraZT1FfMZeGbL9MAG_RnNR53fc4g0M"
    }

    // MARK: - Storage Configuration
    
    /// Supabase Storage bucket names and image handling settings.
    enum Storage {
        /// Bucket name for full-size photos
        static let photosBucket = "bubble-photos"
        
        /// Bucket name for photo thumbnails
        static let thumbnailsBucket = "bubble-thumbnails"
        
        /// Bucket name for bubble cover images
        static let coversBucket = "bubble-covers"
        
        /// Maximum allowed photo size in megabytes (for compression)
        static let maxPhotoSizeMB: Double = 2.0
        
        /// Maximum dimension (width or height) for thumbnails in points
        static let thumbnailMaxDimension: CGFloat = 400
    }

    // MARK: - Pagination Settings
    
    /// Pagination limits for database queries.
    enum Pagination {
        /// Number of photos to fetch per page
        static let photosPerPage = 20
        
        /// Number of comments to fetch per page
        static let commentsPerPage = 50
    }

    // MARK: - Deep Link Configuration
    
    /// Deep link URL scheme configuration for app-to-app navigation.
    enum DeepLink {
        /// Custom URL scheme (e.g., "bulle://")
        static let scheme = "bulle"
        
        /// Path component for join links (e.g., "bulle://join/...")
        static let joinPath = "join"
    }

    // MARK: - UserDefaults Keys
    
    /// Keys for storing data in UserDefaults.
    enum UserDefaults {
        /// Key for the anonymous device identifier
        static let deviceID = "com.bulle.deviceID"
        
        /// Key for the stored username
        static let userName = "com.bulle.userName"
    }
}

