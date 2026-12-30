import SwiftUI
import SwiftDevTools

struct PostListView: View {

    @State private var viewModel: PostListViewModel

    init(viewModel: PostListViewModel = PostListViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    @ObserveInjection var inject

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Posts")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        #if DEBUG
                        DebugConsoleButton()
                        #endif
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Reload Posts", action: viewModel.reloadPosts)
                    }
                }
                .task { viewModel.loadPosts() }
                .onDisappear { viewModel.cancelLoading() }
        }
        .enableInjection()
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            ProgressView("Loading…")
        case .loading:
            if viewModel.posts.isEmpty {
                ProgressView("Loading…")
            } else {
                postList
            }
        case .loaded:
            postList
        case .empty:
            ContentUnavailableView("No Posts", systemImage: "tray")

        case .error(let message):
            ErrorView(message: message, retry: viewModel.loadPosts)
        }
    }

    private var postList: some View {
        List(viewModel.posts) { post in
            PostRow(post: post)
        }
        .listStyle(.insetGrouped)
        .listRowSeparatorTint(.red)
        .listRowSeparator(.visible)
        .refreshable {
            await viewModel.refreshPosts()
        }
        .overlay(alignment: .top) {
            if viewModel.state == .loading {
                ProgressView()
                    .controlSize(.small)
                    .padding(.top, 8)
            }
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
                .lineLimit(4)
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

#if DEBUG

#Preview {
    PostListView(
        viewModel: PostListViewModel(repository: PreviewPostRepository())
    )
}

private struct PreviewPostRepository: PostRepository {
    func fetchPosts() async throws -> [Post] {
        [
            Post(
                id: 1,
                userId: 1,
                title: "Preview post",
                body: "This content is supplied by the preview repository."
            )
        ]
    }
}
#endif


