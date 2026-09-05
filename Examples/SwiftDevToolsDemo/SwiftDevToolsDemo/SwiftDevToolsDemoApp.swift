// SwiftDevToolsDemoApp.swift
import SwiftUI
import SwiftDevTools

@main
struct SwiftDevToolsDemoApp: App {
    init() {
        SwiftDevTools.enable() // no-op in Release — safe to commit
        InjectConfiguration.animation = .interactiveSpring()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
