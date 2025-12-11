import Foundation
import UIKit

//TODO - ACTOR?

public final class ImageCache: @unchecked Sendable {
    private let memoryCache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let ioQueue = DispatchQueue(label: "com.imagelibrary.cache.io", qos: .utility)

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
        await withCheckedContinuation { continuation in
            ioQueue.async { [weak self] in
                guard let self = self else {
                    continuation.resume(returning: nil)
                    return
                }
                
                let fileURL = self.cacheFileURL(forKey: key)

                if let attributes = try? self.fileManager.attributesOfItem(atPath: fileURL.path),
                   let modificationDate = attributes[FileAttributeKey.modificationDate] as? Date {
                    
                    let hours = 4.0
                    let secondsPerHour = 60.0 * 60.0 // 3600 seconds in an hour
                    let fourHours: TimeInterval = hours * secondsPerHour
                    let expirationInterval: TimeInterval = fourHours
                    
                    if Date().timeIntervalSince(modificationDate) > expirationInterval {
                        try? self.fileManager.removeItem(at: fileURL)
                        continuation.resume(returning: nil)
                        return
                    }
                }

                guard let data = try? Data(contentsOf: fileURL), let image = UIImage(data: data) else {
                    continuation.resume(returning: nil)
                    return
                }
                
                self.memoryCache.setObject(image, forKey: key as NSString)
                continuation.resume(returning: image)
            }
        }
    }
//
//    private func diskImage(forKey key: String) async -> UIImage? {
//        await withCheckedContinuation { continuation in
//            ioQueue.async { [weak self] in
//                guard let self = self else {
//                    continuation.resume(returning: nil)
//                    return
//                }
//
//                let fileURL = self.cacheFileURL(forKey: key)
//
//                guard let data = try? Data(contentsOf: fileURL),
//                      let image = UIImage(data: data) else {
//                    continuation.resume(returning: nil)
//                    return
//                }
//
//                // Store in memory cache for faster access next time
//                self.memoryCache.setObject(image, forKey: key as NSString)
//                continuation.resume(returning: image)
//            }
//        }
//    }

    private func storeToDisk(_ image: UIImage, forKey key: String) async {
        await withCheckedContinuation { continuation in
            ioQueue.async { [weak self] in
                guard let self = self else {
                    continuation.resume()
                    return
                }

                let fileURL = self.cacheFileURL(forKey: key)

                if let data = image.pngData() {
                    try? data.write(to: fileURL, options: .atomic)
                }

                continuation.resume()
            }
        }
    }

    private func removeFromDisk(forKey key: String) async {
        await withCheckedContinuation { continuation in
            ioQueue.async { [weak self] in
                guard let self = self else {
                    continuation.resume()
                    return
                }

                let fileURL = self.cacheFileURL(forKey: key)
                try? self.fileManager.removeItem(at: fileURL)

                continuation.resume()
            }
        }
    }

    private func clearDiskCache() async {
        await withCheckedContinuation { continuation in
            ioQueue.async { [weak self] in
                guard let self = self else {
                    continuation.resume()
                    return
                }

                try? self.fileManager.removeItem(at: self.cacheDirectory)
                try? self.fileManager.createDirectory(at: self.cacheDirectory, withIntermediateDirectories: true)

                continuation.resume()
            }
        }
    }

    private func cacheFileURL(forKey key: String) -> URL {
        let filename = key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key
        return cacheDirectory.appendingPathComponent(filename)
    }
}
