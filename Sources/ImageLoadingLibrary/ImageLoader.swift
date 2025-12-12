import Foundation
import UIKit

/// Errors that can occur during image loading
public enum ImageLoaderError: Error {
    case invalidURL
    case networkError(Error)
    case invalidImageData
}

/// Handles downloading and caching of images


/// TODO - should be actor?
///

public final actor ImageLoader {
    private let cache: ImageCache
    private let urlSession: URLSession

    public init(cache: ImageCache = ImageCache(), urlSession: URLSession? = nil) {
        self.cache = cache

        if let session = urlSession {
            self.urlSession = session
        } else {
            let config = URLSessionConfiguration.default
            config.urlCache = nil // We handle our own caching
            self.urlSession = URLSession(configuration: config)
        }
    }

    // MARK: - Public API
    
    /// Reset cach
    public func Reset() async  {
        await cache.clearCache()
    }

    /// Loads an image from the given URL, using cache if available
    public func loadImage(from url: URL) async throws -> UIImage {
        let cacheKey = url.absoluteString

        // Check cache first
        if let cachedImage = await cache.image(forKey: cacheKey) {
            return cachedImage
        }

        // Download image
        let image = try await downloadImage(from: url)

        // Store in cache
        await cache.store(image, forKey: cacheKey)

        return image
    }

    /// Loads an image from a URL string
    public func loadImage(from urlString: String) async throws -> UIImage {
        guard let url = URL(string: urlString) else {
            throw ImageLoaderError.invalidURL
        }
        return try await loadImage(from: url)
    }

    // MARK: - Private Helpers

    private func downloadImage(from url: URL) async throws -> UIImage {
        do {
            let (data, response) = try await urlSession.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                throw ImageLoaderError.networkError(URLError(.badServerResponse))
            }

            guard let image = UIImage(data: data) else {
                throw ImageLoaderError.invalidImageData
            }

            return image
        } catch let error as ImageLoaderError {
            throw error
        } catch {
            throw ImageLoaderError.networkError(error)
        }
    }
}
