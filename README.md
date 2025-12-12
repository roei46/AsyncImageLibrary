# AsyncImageLibrary

A modern, Swift-native image downloading and caching library with support for both **SwiftUI** and **UIKit**.

## Features

- ✅ Async/await image downloading
- ✅ Two-tier caching (memory + disk)
- ✅ 4-hour cache expiration
- ✅ Automatic retry logic (3 attempts with exponential backoff)
- ✅ Thread-safe using Swift actors
- ✅ Manual cache invalidation
- ✅ Error state handling
- ✅ SwiftUI shimmer loading animation
- ✅ **No third-party dependencies**

## Installation

### Swift Package Manager

Add the library to your project using Xcode:

1. File → Add Package Dependencies
2. Enter the repository URL
3. Select version/branch

Or add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/roei46/AsyncImageLibrary.git", from: "1.0.0")
]
```

## Usage

### SwiftUI

```swift
import SwiftUI
import ImageLoadingLibrary

struct ContentView: View {
    let imageLoader = ImageLoader()

    var body: some View {
        // Basic usage with default placeholder
        AsyncImageView(
            url: "https://example.com/image.jpg",
            imageLoader: imageLoader
        )
        .frame(width: 200, height: 200)

        // Custom placeholder
        AsyncImageView(
            url: "https://example.com/image.jpg",
            placeholder: Image(systemName: "photo.circle"),
            imageLoader: imageLoader
        )
        .scaledToFit()
        .frame(height: 300)
    }
}
```

### UIKit

```swift
import UIKit
import ImageLoadingLibrary

class ViewController: UIViewController {
    let imageView = UIImageView()
    let imageLoader = ImageLoader()

    override func viewDidLoad() {
        super.viewDidLoad()

        imageView.setImageAsync(
            from: URL(string: "https://example.com/image.jpg"),
            placeholder: UIImage(systemName: "photo"),
            imageLoader: imageLoader
        )
    }
}
```

### Manual Cache Control

```swift
let imageLoader = ImageLoader()

// Clear all cached images
Task {
    await imageLoader.reset()
}
```

## Architecture

### ImageLoader (Actor)
- Thread-safe image downloading
- Automatic caching
- Retry logic with exponential backoff (1s, 2s delays)

### ImageCache (Actor)
- Two-tier caching: NSCache (memory) + FileManager (disk)
- 4-hour cache expiration
- Automatic cache size management

### AsyncImageView (SwiftUI)
- Displays images with loading states
- Shows shimmer animation while loading
- Shows error icon (red triangle) on failure
- Automatically retries failed downloads

## Running the Example App

1. Open `RoundsAssignmentWorkspace.xcworkspace` in Xcode
2. Select the `RoundsAsignment` scheme
3. Choose a simulator or device
4. Press `Cmd + R` to run

The example app demonstrates:
- Fetching image list from JSON endpoint
- Displaying images in a scrollable list with IDs
- Cache invalidation via "Reset cache" button
- Loading states and error handling

## Requirements

- iOS 15.0+
- Swift 6.2+
- Xcode 16.0+

## How It Works

1. **Request Image**: Call `imageLoader.loadImage(from: url)`
2. **Check Memory Cache**: Returns immediately if found
3. **Check Disk Cache**: Loads from disk if available and not expired (< 4 hours)
4. **Download**: If not cached, downloads with 3 retry attempts
5. **Cache**: Stores in both memory and disk caches
6. **Display**: Shows image or error state

## License

MIT License - See LICENSE file for details

## Author

Roei Baruch
