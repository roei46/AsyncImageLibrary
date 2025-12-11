//
//  ImagesViewModel.swift
//  RoundsAsignment
//
//  Created by roei baruch on 11/12/2025.
//

import Foundation
import Combine
import ImageLoadingLibrary

struct ImageItem: Codable, Identifiable {
    let id: Int
    let imageUrl: String
}

final class ImagesViewModel: ObservableObject {
    @Published var images: [ImageItem] = []
    var imageLoader: ImageLoader
    
    init (imageLoader: ImageLoader = ImageLoader()) {
        self.imageLoader = imageLoader
    }
    
    func fetchImages() async {
       
    }
    
    func Reset() {
        Task {
            await imageLoader.Reset()
        }
    }
    
    func getJSON() {
        guard let url = URL(string: "https://zipoapps-storage-test.nyc3.digitaloceanspaces.com/image_list.json") else { return }
        Task {
            do {
              images =  try await JSONFetcher().fetch([ImageItem].self, from: url)
            } catch {
                print("error")
            }
            
        }
        
//        URLSession.shared.dataTask(with: url) { data, _, _ in
//            guard let jsonData = data else { return }
//            print(String(data: jsonData, encoding: .utf8)!)
//            do {
//                let items = try JSONDecoder().decode([ImageItem].self, from: jsonData)
//                self.images = items
//                print(items)
//            } catch {
//                print("Failed to decode:", error)
//            }
//        }.resume()
    }
}
