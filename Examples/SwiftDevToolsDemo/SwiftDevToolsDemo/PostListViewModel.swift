// PostListViewModel.swift
import Foundation
import Observation
import SwiftDevTools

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
    @ObservationIgnored
    private var loadTask: Task<Void, Never>?
    @ObservationIgnored
    private var requestGeneration = 0

    init(repository: PostRepository = PostRepositoryImpl()) {
        self.repository = repository
    }

    deinit {
        loadTask?.cancel()
    }

    func loadPosts() {
        _ = startLoad(replacingExisting: false)
    }

    func reloadPosts() {
        _ = startLoad(replacingExisting: true)
    }

    func refreshPosts() async {
        guard !Task.isCancelled else { return }
        await startLoad(replacingExisting: true).value
    }

    func cancelLoading() {
        loadTask?.cancel()
        loadTask = nil
        requestGeneration &+= 1

        if state == .loading {
            state = posts.isEmpty ? .idle : .loaded
        }
    }

    @discardableResult
    private func startLoad(replacingExisting: Bool) -> Task<Void, Never> {
        if !replacingExisting, let loadTask {
            return loadTask
        }

        loadTask?.cancel()
        requestGeneration &+= 1
        let generation = requestGeneration
        let repository = repository
        state = .loading
        SwiftDevTools.log("Started loading posts", label: "Posts")

        let task = Task { [weak self] in
            do {
                let fetched = try await repository.fetchPosts()
                guard !Task.isCancelled else { return }
                self?.finishLoading(fetched, generation: generation)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                self?.finishLoading(with: error, generation: generation)
            }
        }

        loadTask = task
        return task
    }

    private func finishLoading(_ fetched: [Post], generation: Int) {
        guard generation == requestGeneration else { return }

        posts = fetched
        state = fetched.isEmpty ? .empty : .loaded
        loadTask = nil
        SwiftDevTools.log("Loaded " + String(fetched.count) + " posts", label: "Posts")
    }

    private func finishLoading(with error: Error, generation: Int) {
        guard generation == requestGeneration else { return }

        state = .error(error.localizedDescription)
        loadTask = nil
        SwiftDevTools.log("Failed to load posts: " + error.localizedDescription, label: "Posts")
    }
}
