import Foundation

/// Génère et persiste un identifiant unique pour ce device
/// Utilisé pour les réactions/commentaires anonymes
class DeviceIdentifier {
    static let shared = DeviceIdentifier()

    private let deviceIDKey = "com.bulle.deviceID"

    private init() {}

    /// Récupère ou crée l'identifiant du device
    var id: String {
        if let existingID = UserDefaults.standard.string(forKey: deviceIDKey) {
            return existingID
        }

        // Créer un nouvel identifiant
        let newID = UUID().uuidString
        UserDefaults.standard.set(newID, forKey: deviceIDKey)
        return newID
    }

    /// Réinitialise l'identifiant (pour les tests)
    func reset() {
        UserDefaults.standard.removeObject(forKey: deviceIDKey)
    }
}
