// PostListView.swift
import SwiftUI
import SwiftDevTools
import Inject

struct PostListView: View {
    @StateObject private var viewModel: PostListViewModel

    init(viewModel: PostListViewModel = PostListViewModel()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    @ObserveInjection var inject

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Posts")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        #if DEBUG
                        SwiftDevTools.DebugConsoleButton()
                        #endif
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Reload") { viewModel.loadPosts() }
                    }
                }
                .task { viewModel.loadPosts() }
        }
        .enableInjection()
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading where viewModel.posts.isEmpty:
            ProgressView("Loading…")

        case .loaded, .loading:
            List(viewModel.posts) { post in
                PostRow(post: post)
            }
            .refreshable { viewModel.loadPosts() }

        case .empty:
            ContentUnavailableView("No Posts", systemImage: "tray")

        case .error(let message):
            ErrorView(message: message, retry: viewModel.loadPosts)
        }
    }
}

struct PostRow: View {
    let post: Post

    @ObserveInjection var inject

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(post.title.capitalized)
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
    PostListView()
}
