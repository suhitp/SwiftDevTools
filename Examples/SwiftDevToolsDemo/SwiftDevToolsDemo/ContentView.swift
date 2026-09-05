// ContentView.swift
import SwiftUI
import SwiftDevTools
import Inject

struct ContentView: View {
    @State private var posts: [Post] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    @ObserveInjection var inject

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading…")
                } else if let error = errorMessage {
                    ErrorView(message: error, retry: loadPosts)
                } else {
                    List(posts) { post in
                        PostRow(post: post)
                    }
                }
            }
            .navigationTitle("SwiftDevTools Demo")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    #if DEBUG
                    SwiftDevTools.DebugConsoleButton()
                    #endif
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reload") { loadPosts() }
                }
            }
            .task { loadPosts() }
        }
        .enableInjection()
    }

    private func loadPosts() {
        isLoading = true
        errorMessage = nil
        Task {
            do {
                posts = try await PostService.fetchPosts()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
}

struct PostRow: View {
    let post: Post

    @ObserveInjection var inject

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(post.title)
                .font(.headline)
            Text(post.body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
        .enableInjection()
    }
}

struct ErrorView: View {
    let message: String
    let retry: () -> Void

    @ObserveInjection var inject

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.red)
            Text(message)
                .multilineTextAlignment(.center)
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .enableInjection()
    }
}

#Preview {
    ContentView()
}
