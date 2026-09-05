// SwiftDevToolsDemoApp.swift
import SwiftUI
import SwiftDevTools

@main
struct SwiftDevToolsDemoApp: App {
    init() {
        SwiftDevTools.enable()
        InjectConfiguration.animation = .interactiveSpring()
    }

    var body: some Scene {
        WindowGroup {
            PostListView()
        }
    }
}
