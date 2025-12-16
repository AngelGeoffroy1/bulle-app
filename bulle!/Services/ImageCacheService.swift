import Foundation
import UIKit

/// Service de mise en cache des images avec support mémoire et disque
actor ImageCacheService {
    static let shared = ImageCacheService()
    
    // MARK: - Cache Configuration
    
    /// Taille maximale du cache mémoire (100 Mo par défaut)
    private let maxMemoryCacheSize: Int = 100 * 1024 * 1024
    
    /// Taille maximale du cache disque (500 Mo par défaut)
    private let maxDiskCacheSize: Int = 500 * 1024 * 1024
    
    /// Durée de vie du cache disque (7 jours par défaut)
    private let diskCacheMaxAge: TimeInterval = 7 * 24 * 60 * 60
    
    // MARK: - Cache Storage
    
    /// Cache mémoire utilisant NSCache pour la gestion automatique de la mémoire
    private let memoryCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.name = "com.bulle.imageCache"
        cache.countLimit = 100 // Maximum 100 images en mémoire
        cache.totalCostLimit = 100 * 1024 * 1024 // 100 Mo
        return cache
    }()
    
    /// URL du répertoire de cache disque
    private lazy var diskCacheURL: URL = {
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        let imageCacheURL = cacheDirectory.appendingPathComponent("ImageCache", isDirectory: true)
        
        // Créer le répertoire s'il n'existe pas
        if !FileManager.default.fileExists(atPath: imageCacheURL.path) {
            try? FileManager.default.createDirectory(at: imageCacheURL, withIntermediateDirectories: true)
        }
        
        return imageCacheURL
    }()
    
    /// Sessions URL partagées pour les téléchargements
    private let urlSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.urlCache = URLCache(
            memoryCapacity: 50 * 1024 * 1024, // 50 Mo
            diskCapacity: 100 * 1024 * 1024, // 100 Mo
            diskPath: "URLImageCache"
        )
        config.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: config)
    }()
    
    // MARK: - Initialization
    
    private init() {
        // Nettoyer le cache disque au démarrage
        Task {
            await cleanupDiskCache()
        }
    }
    
    // MARK: - Public API
    
    /// Charge une image depuis le cache ou la télécharge si nécessaire
    /// - Parameters:
    ///   - url: URL de l'image à charger
    ///   - cacheKey: Clé unique pour le cache (optionnel, utilise l'URL par défaut)
    /// - Returns: L'image chargée ou nil si erreur
    func loadImage(from url: URL, cacheKey: String? = nil) async -> UIImage? {
        let key = cacheKey ?? url.absoluteString
        
        // 1. Vérifier le cache mémoire
        if let cachedImage = getFromMemoryCache(key: key) {
            print("🎯 Image trouvée dans le cache mémoire: \(key.suffix(20))")
            return cachedImage
        }
        
        // 2. Vérifier le cache disque
        if let diskImage = await getFromDiskCache(key: key) {
            print("💾 Image trouvée dans le cache disque: \(key.suffix(20))")
            // Stocker aussi en mémoire pour les accès futurs
            saveToMemoryCache(image: diskImage, key: key)
            return diskImage
        }
        
        // 3. Télécharger l'image
        print("🌐 Téléchargement de l'image: \(key.suffix(20))")
        do {
            let (data, response) = try await urlSession.data(from: url)
            
            // Vérifier la réponse HTTP
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                print("❌ Erreur HTTP lors du téléchargement de l'image")
                return nil
            }
            
            guard let image = UIImage(data: data) else {
                print("❌ Impossible de créer l'image depuis les données")
                return nil
            }
            
            // Sauvegarder dans les deux caches
            saveToMemoryCache(image: image, key: key)
            await saveToDiskCache(data: data, key: key)
            
            print("✅ Image téléchargée et mise en cache: \(key.suffix(20))")
            return image
            
        } catch {
            print("❌ Erreur lors du téléchargement de l'image: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Précharge une liste d'images en arrière-plan
    /// - Parameter urls: Liste des URLs à précharger
    func preloadImages(urls: [URL]) async {
        await withTaskGroup(of: Void.self) { group in
            for url in urls {
                group.addTask {
                    _ = await self.loadImage(from: url)
                }
            }
        }
    }
    
    /// Supprime une image du cache
    /// - Parameter key: Clé de l'image à supprimer
    func removeImage(key: String) async {
        // Supprimer du cache mémoire
        removeFromMemoryCache(key: key)
        
        // Supprimer du cache disque
        await removeFromDiskCache(key: key)
    }
    
    /// Vide complètement le cache
    func clearAllCache() async {
        // Vider le cache mémoire
        memoryCache.removeAllObjects()
        
        // Vider le cache disque
        do {
            let fileManager = FileManager.default
            let files = try fileManager.contentsOfDirectory(at: diskCacheURL, includingPropertiesForKeys: nil)
            for file in files {
                try fileManager.removeItem(at: file)
            }
            print("🗑️ Cache images vidé")
        } catch {
            print("❌ Erreur lors du vidage du cache: \(error)")
        }
    }
    
    /// Retourne la taille actuelle du cache disque en octets
    func getDiskCacheSize() async -> Int {
        do {
            let fileManager = FileManager.default
            let files = try fileManager.contentsOfDirectory(at: diskCacheURL, includingPropertiesForKeys: [.fileSizeKey])
            
            var totalSize = 0
            for file in files {
                let attributes = try file.resourceValues(forKeys: [.fileSizeKey])
                totalSize += attributes.fileSize ?? 0
            }
            return totalSize
        } catch {
            return 0
        }
    }
    
    // MARK: - Memory Cache
    
    private func getFromMemoryCache(key: String) -> UIImage? {
        memoryCache.object(forKey: key as NSString)
    }
    
    private func saveToMemoryCache(image: UIImage, key: String) {
        // Calculer le coût approximatif de l'image (largeur × hauteur × 4 bytes par pixel)
        let cost = Int(image.size.width * image.size.height * 4)
        memoryCache.setObject(image, forKey: key as NSString, cost: cost)
    }
    
    private func removeFromMemoryCache(key: String) {
        memoryCache.removeObject(forKey: key as NSString)
    }
    
    // MARK: - Disk Cache
    
    private func diskCacheFilePath(for key: String) -> URL {
        // Créer un nom de fichier sûr à partir de la clé (hash MD5)
        let fileName = key.data(using: .utf8)?.base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "+", with: "-")
            .prefix(100) ?? "unknown"
        return diskCacheURL.appendingPathComponent(String(fileName) + ".cache")
    }
    
    private func getFromDiskCache(key: String) async -> UIImage? {
        let filePath = diskCacheFilePath(for: key)
        
        guard FileManager.default.fileExists(atPath: filePath.path) else {
            return nil
        }
        
        do {
            // Vérifier l'âge du fichier
            let attributes = try FileManager.default.attributesOfItem(atPath: filePath.path)
            if let modificationDate = attributes[.modificationDate] as? Date {
                let age = Date().timeIntervalSince(modificationDate)
                if age > diskCacheMaxAge {
                    // Fichier trop vieux, le supprimer
                    try FileManager.default.removeItem(at: filePath)
                    return nil
                }
            }
            
            // Charger l'image
            let data = try Data(contentsOf: filePath)
            return UIImage(data: data)
        } catch {
            print("❌ Erreur lecture cache disque: \(error)")
            return nil
        }
    }
    
    private func saveToDiskCache(data: Data, key: String) async {
        let filePath = diskCacheFilePath(for: key)
        
        do {
            try data.write(to: filePath, options: .atomic)
        } catch {
            print("❌ Erreur écriture cache disque: \(error)")
        }
    }
    
    private func removeFromDiskCache(key: String) async {
        let filePath = diskCacheFilePath(for: key)
        try? FileManager.default.removeItem(at: filePath)
    }
    
    /// Nettoie les fichiers expirés et maintient la taille du cache
    private func cleanupDiskCache() async {
        do {
            let fileManager = FileManager.default
            let files = try fileManager.contentsOfDirectory(
                at: diskCacheURL,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]
            )
            
            var totalSize = 0
            var fileInfos: [(url: URL, date: Date, size: Int)] = []
            
            for file in files {
                let attributes = try file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
                let modDate = attributes.contentModificationDate ?? Date.distantPast
                let size = attributes.fileSize ?? 0
                
                // Supprimer les fichiers trop vieux
                if Date().timeIntervalSince(modDate) > diskCacheMaxAge {
                    try fileManager.removeItem(at: file)
                    print("🧹 Fichier cache expiré supprimé")
                    continue
                }
                
                totalSize += size
                fileInfos.append((file, modDate, size))
            }
            
            // Si le cache est trop gros, supprimer les fichiers les plus vieux
            if totalSize > maxDiskCacheSize {
                print("🧹 Cache trop gros (\(totalSize / 1024 / 1024) Mo), nettoyage...")
                
                // Trier par date (les plus vieux d'abord)
                let sorted = fileInfos.sorted { $0.date < $1.date }
                
                for info in sorted {
                    if totalSize <= maxDiskCacheSize / 2 {
                        break
                    }
                    
                    try fileManager.removeItem(at: info.url)
                    totalSize -= info.size
                }
                
                print("🧹 Nettoyage terminé, taille restante: \(totalSize / 1024 / 1024) Mo")
            }
            
        } catch {
            print("❌ Erreur lors du nettoyage du cache: \(error)")
        }
    }
}

// MARK: - Convenience Extension for Common Use Cases

extension ImageCacheService {
    /// Charge une image de couverture de bulle
    func loadCoverImage(path: String) async -> UIImage? {
        guard let url = await StorageService.shared.getPublicURL(
            bucket: Constants.Storage.coversBucket,
            path: path
        ) else { return nil }
        
        let cacheKey = "cover:\(path)"
        return await loadImage(from: url, cacheKey: cacheKey)
    }
    
    /// Charge une thumbnail de photo
    func loadThumbnail(path: String) async -> UIImage? {
        guard let url = await PhotoService.shared.getThumbnailURL(thumbnailPath: path) else { return nil }
        
        let cacheKey = "thumb:\(path)"
        return await loadImage(from: url, cacheKey: cacheKey)
    }
    
    /// Charge une photo en taille réelle
    func loadFullPhoto(path: String) async -> UIImage? {
        guard let url = await PhotoService.shared.getPhotoURL(storagePath: path) else { return nil }
        
        let cacheKey = "photo:\(path)"
        return await loadImage(from: url, cacheKey: cacheKey)
    }
}
