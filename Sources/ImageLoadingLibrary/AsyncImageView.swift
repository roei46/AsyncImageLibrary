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
//TODO- check what to pick

//struct ShimmeringModifier: ViewModifier {
//    @State private var phase: CGFloat = 0
//
//    func body(content: Content) -> some View {
//        content
//            // Hide the actual content while loading
//            .opacity(phase == 0 ? 0.0 : 1.0) // Optional: Adjust opacity for the base content
//            .overlay(
//                // Use a ZStack to place the shimmer effect over the content
//                ZStack {
//                    if phase == 0 { // Only show shimmer when loading
//                        content
//                            .opacity(0) // Keep the shape but hide the color
//                            .overlay(
//                                LinearGradient(
//                                    gradient: Gradient(stops: [
//                                        Gradient.Stop(color: Color.gray.opacity(0.3), location: 0),
//                                        Gradient.Stop(color: Color.gray.opacity(1.0), location: 0.5), // The "shine"
//                                        Gradient.Stop(color: Color.gray.opacity(0.3), location: 1.0)
//                                    ]),
//                                    startPoint: UnitPoint(x: -1.0 + phase, y: 0.5),
//                                    endPoint: UnitPoint(x: 0.0 + phase, y: 0.5)
//                                )
//                                .mask(content) // Mask the gradient to the shape of the content
//                            )
//                    }
//                }
//            )
//            .onAppear {
//                withAnimation(Animation.linear(duration: 1.5).repeatForever(autoreverses: false)) {
//                    // Animate the 'phase' to move the gradient across the view
//                    phase = 2.0
//                }
//            }
//    }
//}

extension View {
    /// Applies a shimmering loading effect to the view.
    func shimmering() -> some View {
        self.modifier(ShimmerModifier())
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
                placeholder
                    .resizable()
                    .shimmering()
            }
        }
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
    ///   - imageLoader: The ImageLoader instance to use (creates a new one by default)
    public init(url: String, imageLoader: ImageLoader = ImageLoader()) {
        self.init(url: url, placeholder: Image(systemName: "photo"), imageLoader: imageLoader)
    }

    /// Creates an AsyncImageView with a default system placeholder
    /// - Parameters:
    ///   - url: The URL of the image to load
    ///   - imageLoader: The ImageLoader instance to use (creates a new one by default)
    public init(url: URL?, imageLoader: ImageLoader = ImageLoader()) {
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

        Task {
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
