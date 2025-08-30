//
//  ShuttrlyAppApp.swift
//  ShuttrlyApp
//
//  Created by Jules Antoine on 27/08/2025.
//

import SwiftUI

@main
struct ShuttrlyAppApp: App {
    
    init() {
        if let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first {
            print("Caches directory:", cacheDir.path)
        }
        if let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let profileImagesDir = documentsDir.appendingPathComponent("ProfileImages")
            print("ProfileImages path:", profileImagesDir.path)
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
