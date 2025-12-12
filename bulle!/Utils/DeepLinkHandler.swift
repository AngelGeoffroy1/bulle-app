import Foundation
import SwiftUI

@Observable
class DeepLinkHandler {
    var pendingBubbleToken: String?

    func handle(_ url: URL) {
        // Format: bulle://join/{share_token}
        guard url.scheme == "bulle" else { return }

        let pathComponents = url.pathComponents.filter { $0 != "/" }

        if pathComponents.count >= 2,
           pathComponents[0] == "join" {
            let token = pathComponents[1]
            pendingBubbleToken = token
        }
    }

    func clearPendingLink() {
        pendingBubbleToken = nil
    }
}
