import Foundation
import UIKit

public final actor ImageCache {
    private let memoryCache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL

    public init(maxMemoryCount: Int = 100, maxMemoryCost: Int = 50 * 1024 * 1024) {
        // Set up cache directory
        let cachePath = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        cacheDirectory = cachePath.appendingPathComponent("ImageCache", isDirectory: true)

        // Create cache directory if it doesn't exist
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        // Configure memory cache
        memoryCache.countLimit = maxMemoryCount
        memoryCache.totalCostLimit = maxMemoryCost
    }

    // MARK: - Public API

    /// Retrieves an image from cache (memory or disk)
    public func image(forKey key: String) async -> UIImage? {
        // Check memory cache first
        if let cachedImage = memoryCache.object(forKey: key as NSString) {
            return cachedImage
        }

        // Check disk cache
        return await diskImage(forKey: key)
    }

    /// Stores an image in both memory and disk cache
    public func store(_ image: UIImage, forKey key: String) async {
        // Store in memory
        memoryCache.setObject(image, forKey: key as NSString)

        // Store on disk
        await storeToDisk(image, forKey: key)
    }

    /// Removes an image from both memory and disk cache
    public func removeImage(forKey key: String) async {
        // Remove from memory
        memoryCache.removeObject(forKey: key as NSString)

        // Remove from disk
        await removeFromDisk(forKey: key)
    }

    /// Clears all cached images from memory and disk
    public func clearCache() async {
        // Clear memory cache
        memoryCache.removeAllObjects()

        // Clear disk cache
        await clearDiskCache()
    }

    // MARK: - Private Helpers
    
    private func diskImage(forKey key: String) async -> UIImage? {
        await Task { () -> UIImage? in
            let fileURL = cacheFileURL(forKey: key)

            if let attributes = try? fileManager.attributesOfItem(atPath: fileURL.path),
               let modificationDate = attributes[FileAttributeKey.modificationDate] as? Date {

                let expirationInterval: TimeInterval = 4 * 60 * 60 // 4 hours

                if Date().timeIntervalSince(modificationDate) > expirationInterval {
                    try? fileManager.removeItem(at: fileURL)
                    return nil
                }
            }

            guard let data = try? Data(contentsOf: fileURL),
                  let image = UIImage(data: data) else {
                return nil
            }

            return image
        }.value.map { image in
            memoryCache.setObject(image, forKey: key as NSString)
            return image
        }
    }

    private func storeToDisk(_ image: UIImage, forKey key: String) async {
        await Task { () -> Void in
            let fileURL = cacheFileURL(forKey: key)

            if let data = image.pngData() {
                try? data.write(to: fileURL, options: .atomic)
            }
        }.value
    }

    private func removeFromDisk(forKey key: String) async {
        await Task { () -> Void in
            let fileURL = cacheFileURL(forKey: key)
            try? fileManager.removeItem(at: fileURL)
        }.value
    }

    private func clearDiskCache() async {
        await Task { () -> Void in
            try? fileManager.removeItem(at: cacheDirectory)
            try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        }.value
    }

    private func cacheFileURL(forKey key: String) -> URL {
        let filename = key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key
        return cacheDirectory.appendingPathComponent(filename)
    }
}
