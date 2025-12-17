# Secrets Configuration

This directory contains the `Secrets.swift` file which stores sensitive API keys.

## Setup for new developers

1. Create a file named `Secrets.swift` in this directory
2. Add the following content:

```swift
import Foundation

enum Secrets {
    static let supabaseURL = "YOUR_SUPABASE_PROJECT_URL"
    static let supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY"
}
```

3. Replace the placeholder values with your actual Supabase credentials from your dashboard.

⚠️ **Important**: `Secrets.swift` is excluded from git via `.gitignore`. Never commit API keys!
