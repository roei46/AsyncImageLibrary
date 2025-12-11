//
//  ContentView.swift
//  RoundsAsignment
//
//  Created by roei baruch on 10/12/2025.
//

import SwiftUI
import ImageLoadingLibrary
import Combine


struct ContentView: View {
    @ObservedObject var viewModel: ImagesViewModel
    
    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(viewModel.images) { image in
                    AsyncImageView(url: image.imageUrl, placeholder: Image(systemName: "photo.on.rectangle.angled"), imageLoader: viewModel.imageLoader)
                        .scaledToFit()
                        .frame(height: 200)
                        .cornerRadius(8)
                        .shadow(radius: 2)
                        .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .onAppear {
            viewModel.getJSON()
        }
        
        Button("Reset cache") {
            viewModel.Reset()
        }
    }
}

#Preview {
    ContentView(viewModel: ImagesViewModel(imageLoader: ImageLoader()))
}
