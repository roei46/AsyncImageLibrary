import SwiftUI

/// A SwiftUI view that asynchronously loads and displays an image from a URL
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1.0

    func body(content: Content) -> some View {
        content
            .overlay(
                LinearGradient(
                    gradient: Gradient(colors: [Color.gray.opacity(0.3), Color.gray.opacity(0.6), Color.gray.opacity(0.3)]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .mask(content)
                .rotationEffect(.degrees(30))
                .offset(x: phase * 300) // המרחק שה-gradient נע
            )
            .onAppear {
                withAnimation(
                    Animation.linear(duration: 1.0).repeatForever(autoreverses: false)
                ) {
                    phase = 1.0
                }
            }
    }
}

extension View {
    /// Applies a shimmering loading effect to the view.
    func shimmering() -> some View {
        self.modifier(ShimmerModifier())
    }

    /// Helper to conditionally apply view modifications
    func apply<V: View>(@ViewBuilder transform: (Self) -> V) -> V {
        transform(self)
    }
}

public struct AsyncImageView: View {
    private let url: URL?
    private let placeholder: Image
    private let imageLoader: ImageLoader

    @State private var loadedImage: UIImage?
    @State private var isLoading = false
    @State private var loadError: Error?

    /// Creates an AsyncImageView
    /// - Parameters:
    ///   - url: The URL string of the image to load
    ///   - placeholder: The placeholder image to show while loading or on error
    ///   - imageLoader: The ImageLoader instance to use (creates a new one by default)
    public init(url: String, placeholder: Image, imageLoader: ImageLoader) {
        self.url = URL(string: url)
        self.placeholder = placeholder
        self.imageLoader = imageLoader
    }

    /// Creates an AsyncImageView
    /// - Parameters:
    ///   - url: The URL of the image to load
    ///   - placeholder: The placeholder image to show while loading or on error
    ///   - imageLoader: The ImageLoader instance to use (creates a new one by default)
    public init(url: URL?, placeholder: Image, imageLoader: ImageLoader) {
        self.url = url
        self.placeholder = placeholder
        self.imageLoader = imageLoader
    }

    public var body: some View {
        Group {
            if let loadedImage = loadedImage {
                Image(uiImage: loadedImage)
                    .resizable()
            } else {
                (loadError != nil ? Image(systemName: "exclamationmark.triangle") : placeholder)
                    .resizable()
                    .foregroundColor(loadError != nil ? .red : nil)
                    .opacity(loadError != nil ? 0.5 : 1.0)
                    .apply { view in
                        loadError != nil ? AnyView(view) : AnyView(view.shimmering())
                    }
            }
        }
        .id(url)
        .task {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard let url = url else { return }
        guard !isLoading else { return }

        isLoading = true
        loadError = nil

        do {
            let image = try await imageLoader.loadImage(from: url)
            loadedImage = image
        } catch {
            loadError = error
            print("Failed to load image from \(url): \(error)")
        }

        isLoading = false
    }
}

/// Extension to provide convenience initializers with system placeholder
extension AsyncImageView {
    /// Creates an AsyncImageView with a default system placeholder
    /// - Parameters:
    ///   - url: The URL string of the image to load
    ///   - imageLoader: The ImageLoader instance to use
    /// - Important: Pass a shared ImageLoader instance for proper caching across views.
    ///   Creating a new ImageLoader() for each view defeats caching.
    public init(url: String, imageLoader: ImageLoader) {
        self.init(url: url, placeholder: Image(systemName: "photo"), imageLoader: imageLoader)
    }

    /// Creates an AsyncImageView with a default system placeholder
    /// - Parameters:
    ///   - url: The URL of the image to load
    ///   - imageLoader: The ImageLoader instance to use
    /// - Important: Pass a shared ImageLoader instance for proper caching across views.
    ///   Creating a new ImageLoader() for each view defeats caching.
    public init(url: URL?, imageLoader: ImageLoader) {
        self.init(url: url, placeholder: Image(systemName: "photo"), imageLoader: imageLoader)
    }
}

public extension UIImageView {
    func setImageAsync(
        from url: URL?,
        placeholder: UIImage? = nil,
        imageLoader: ImageLoader = ImageLoader()
    ) {
        guard let url = url else {
            self.image = placeholder
            return
        }

        self.image = placeholder

        Task { [weak self] in
            guard let self = self else { return }
            do {
                let image = try await imageLoader.loadImage(from: url)
                await MainActor.run {
                    self.image = image
                }
            } catch {
                print("Failed to load image:", error)
            }
        }
    }
}
