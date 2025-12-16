import Foundation

enum Constants {
    // Supabase
    enum Supabase {
        static let projectURL = "https://rcxitqbouejptnffsebd.supabase.co"
        static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJjeGl0cWJvdWVqcHRuZmZzZWJkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjU1NDMzNTksImV4cCI6MjA4MTExOTM1OX0.1EFYV3bZFMvzBraZT1FfMZeGbL9MAG_RnNR53fc4g0M"
    }

    // Storage
    enum Storage {
        static let photosBucket = "bubble-photos"
        static let thumbnailsBucket = "bubble-thumbnails"
        static let coversBucket = "bubble-covers"
        static let maxPhotoSizeMB: Double = 2.0
        static let thumbnailMaxDimension: CGFloat = 400
    }

    // Pagination
    enum Pagination {
        nonisolated(unsafe) static let photosPerPage = 20
        nonisolated(unsafe) static let commentsPerPage = 50
    }

    // Deep Links
    enum DeepLink {
        static let scheme = "bulle"
        static let joinPath = "join"
    }

    // User Defaults Keys
    enum UserDefaults {
        static let deviceID = "com.bulle.deviceID"
        static let userName = "com.bulle.userName"
    }
}
