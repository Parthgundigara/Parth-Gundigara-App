//
//  Parth_Gundigara_AppApp.swift
//  Parth Gundigara App
//
//  Created by Apple on 28/11/25.
//

import SwiftUI

@main
struct Parth_Gundigara_AppApp: App {
    @StateObject private var themeViewModel = ThemeViewModel(themeService: ThemeService())

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(themeViewModel.preferredColorScheme)
                .environmentObject(themeViewModel)
        }
    }
}
