// PostListViewModel.swift
import Foundation
import SwiftUI

@MainActor
final class PostListViewModel: ObservableObject {
    enum ViewState: Equatable {
        case idle
        case loading
        case loaded
        case empty
        case error(String)
    }

    @Published private(set) var state: ViewState = .idle
    @Published private(set) var posts: [Post] = []

    private let repository: PostRepository

    init(repository: PostRepository = PostRepositoryImpl()) {
        self.repository = repository
    }

    func loadPosts() {
        guard state != .loading else { return }

        state = .loading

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
