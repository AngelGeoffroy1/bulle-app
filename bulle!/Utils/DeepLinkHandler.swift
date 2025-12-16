import Foundation
import SwiftUI

@Observable
class DeepLinkHandler {
    var pendingBubbleToken: String?

    func handle(_ url: URL) {
        print("🔗 Deep link reçu: \(url.absoluteString)")
        
        // Format attendu: bulle://join/{share_token}
        guard url.scheme == "bulle" else {
            print("❌ Schéma invalide: \(url.scheme ?? "nil")")
            return
        }
        
        // Pour bulle://join/abc123
        // url.host = "join"
        // url.pathComponents = ["/", "abc123"] ou simplement le path
        
        // Méthode 1: Utiliser host et path
        if let host = url.host, host == "join" {
            // Le token est dans le path
            let path = url.path
            let token = path.hasPrefix("/") ? String(path.dropFirst()) : path
            
            if !token.isEmpty {
                pendingBubbleToken = token
                print("✅ Token extrait (via host): \(token)")
                return
            }
        }
        
        // Méthode 2: Fallback avec pathComponents
        let pathComponents = url.pathComponents.filter { $0 != "/" }
        print("📋 Path components: \(pathComponents)")
        
        if pathComponents.count >= 2,
           pathComponents[0] == "join" {
            let token = pathComponents[1]
            pendingBubbleToken = token
            print("✅ Token extrait (via pathComponents): \(token)")
        } else if pathComponents.count == 1, url.host == "join" {
            // Le host est "join" et le seul pathComponent est le token
            let token = pathComponents[0]
            pendingBubbleToken = token
            print("✅ Token extrait (host=join, path=token): \(token)")
        } else {
            print("❌ Format d'URL invalide")
        }
    }

    func clearPendingLink() {
        pendingBubbleToken = nil
    }
}
