import Foundation

/// Errors that can occur during JSON fetching
public enum JSONFetcherError: Error {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case invalidResponse
}

/// Handles fetching and decoding JSON from URLs
public struct JSONFetcher {

    private let urlSession: URLSession

    public init(urlSession: URLSession = URLSession.shared) {
        self.urlSession = urlSession
    }

    // MARK: - Public API

    /// Fetches and decodes JSON from a URL
    /// - Parameters:
    ///   - type: The Decodable type to decode the JSON into
    ///   - url: The URL to fetch from
    /// - Returns: The decoded object
    public func fetch<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        do {
            let (data, response) = try await urlSession.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                throw JSONFetcherError.invalidResponse
            }

            let decoder = JSONDecoder()
            do {
                let result = try decoder.decode(T.self, from: data)
                return result
            } catch {
                throw JSONFetcherError.decodingError(error)
            }
        } catch let error as JSONFetcherError {
            throw error
        } catch {
            throw JSONFetcherError.networkError(error)
        }
    }

    /// Fetches and decodes JSON from a URL string
    /// - Parameters:
    ///   - type: The Decodable type to decode the JSON into
    ///   - urlString: The URL string to fetch from
    /// - Returns: The decoded object
    public func fetch<T: Decodable>(_ type: T.Type, from urlString: String) async throws -> T {
        guard let url = URL(string: urlString) else {
            throw JSONFetcherError.invalidURL
        }
        return try await fetch(type, from: url)
    }
}
