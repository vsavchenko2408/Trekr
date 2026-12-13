//
//  TrekrApp.swift
//  Trekr
//
//  Created by Der Meister on 13/12/2026.
//

import SwiftUI
import Foundation

/// Ключі налаштувань (@AppStorage)
enum SettingsKey {
    static let loadLimit = "loadLimit"
    static let hideNoDistance = "hideNoDistance"
    static let listFilter = "listFilter"
}

@main
struct TrekrApp: App {
    @StateObject private var model = WorkoutStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
        }
    }
}
