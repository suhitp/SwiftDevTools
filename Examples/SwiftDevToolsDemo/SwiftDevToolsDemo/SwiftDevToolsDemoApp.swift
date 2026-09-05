// SwiftDevToolsDemoApp.swift
import SwiftUI
import SwiftDevTools

@main
struct SwiftDevToolsDemoApp: App {
    init() {
        SwiftDevTools.enable()
    }

    var body: some Scene {
        WindowGroup {
            PostListView()
        }
    }
}
