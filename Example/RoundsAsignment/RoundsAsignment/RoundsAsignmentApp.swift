//
//  RoundsAsignmentApp.swift
//  RoundsAsignment
//
//  Created by roei baruch on 10/12/2025.
//

import SwiftUI

@main
struct RoundsAsignmentApp: App {
    @StateObject var viewModel = ImagesViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
    }
}
