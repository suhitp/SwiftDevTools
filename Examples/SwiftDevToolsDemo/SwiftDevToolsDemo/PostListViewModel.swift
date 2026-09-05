// PostListViewModel.swift
import Foundation
import Observation

@Observable
@MainActor
final class PostListViewModel {
    enum ViewState: Equatable {
        case idle
        case loading
        case loaded
        case empty
        case error(String)
    }

    private(set) var state: ViewState = .idle
    private(set) var posts: [Post] = []

    private let repository: PostRepository

    init(repository: PostRepository = PostRepositoryImpl()) {
        self.repository = repository
    }

    func loadPosts() {
        guard state != .loading else { return }

        state = .loading

        let repository = repository
        Task {
            do {
                let fetched = try await repository.fetchPosts()
                posts = fetched
                state = fetched.isEmpty ? .empty : .loaded
            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }
}
