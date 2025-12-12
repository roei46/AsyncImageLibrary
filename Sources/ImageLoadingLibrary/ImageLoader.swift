import Foundation
import UIKit

/// Errors that can occur during image loading
public enum ImageLoaderError: Error {
    case invalidURL
    case networkError(Error)
    case invalidImageData
}

/// Handles downloading and caching of images
public final actor ImageLoader {
    private let cache: ImageCache
    private let urlSession: URLSession
    private var ongoingRequests: [String: Task<UIImage, Error>] = [:]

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

    /// Reset cache
    public func reset() async  {
        await cache.clearCache()
    }

    /// Loads an image from the given URL, using cache if available
    public func loadImage(from url: URL) async throws -> UIImage {
        let cacheKey = url.absoluteString

        // Check cache first
        if let cachedImage = await cache.image(forKey: cacheKey) {
            return cachedImage
        }

        // Check if already downloading this URL (deduplication)
        if let existingTask = ongoingRequests[cacheKey] {
            return try await existingTask.value
        }

        // Create new download task
        let task = Task<UIImage, Error> {
            let image = try await downloadImageWithRetry(from: url)
            await cache.store(image, forKey: cacheKey)
            return image
        }

        ongoingRequests[cacheKey] = task

        do {
            let image = try await task.value
            ongoingRequests[cacheKey] = nil
            return image
        } catch {
            ongoingRequests[cacheKey] = nil
            throw error
        }
    }

    /// Loads an image from a URL string
    public func loadImage(from urlString: String) async throws -> UIImage {
        guard let url = URL(string: urlString) else {
            throw ImageLoaderError.invalidURL
        }
        return try await loadImage(from: url)
    }

    // MARK: - Private Helpers

    private func downloadImageWithRetry(from url: URL, maxAttempts: Int = 3) async throws -> UIImage {
        var lastError: Error?

        for attempt in 1...maxAttempts {
            do {
                return try await downloadImage(from: url)
            } catch {
                lastError = error
                if attempt < maxAttempts {
                    // Wait before retry: 1s, 2s (exponential backoff)
                    try await Task.sleep(nanoseconds: UInt64(attempt) * 1_000_000_000)
                }
            }
        }

        throw lastError ?? ImageLoaderError.networkError(URLError(.unknown))
    }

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
