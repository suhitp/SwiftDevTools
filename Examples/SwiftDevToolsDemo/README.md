# SwiftDevTools Demo

A minimal SwiftUI app in MVI architecture showing how SwiftDevTools wires into a real project. Built with the Observation framework (iOS 17+) targeting iOS 18.

## What it demonstrates

- **Observation framework** — `@Observable` ViewModel, no `@Published` or `@StateObject`
- **Inject hot reload** — edit any view and save (⌘S), changes appear instantly without rebuilding
- **Pulse network logging** — tap "View Logs" to see the captured API request
- **Protocol-based dependency injection** — `PostRepository` protocol with `PostRepositoryImpl` injected
- **Enum-driven ViewState** — single source of truth for all view states
- **Debug-only safety** — all dev tools compile to no-ops in Release builds

## Architecture

```
View (PostListView) ──binds──▶ ViewModel (PostListViewModel) ──calls──▶ Repository (PostRepositoryImpl)
        │                              │                                       │
   @Bindable                        @Observable                               │
                                                                    Service (PostAPIServiceImpl)
                                                                         URLSession (logged by Pulse)
```

## Requirements

- iOS 18.0+
- Xcode 16+
- Swift 6+

## Run it

1. Create a new iOS App project in Xcode (SwiftUI, iOS 18+)
2. Add SwiftDevTools: File → Add Package Dependencies → `https://github.com/suhitp/SwiftDevTools.git`
3. Replace the generated files with the ones in this folder
4. Build and run (⌘R) on any iOS Simulator

## Activate the tools

**Hot reload:**
1. Launch `/Applications/InjectionNext.app` from the menu bar
2. Choose "Launch Xcode" from its menu
3. Re-open this project in that Xcode instance
4. Run the app, then edit any `.swift` view and press ⌘S — the simulator updates live

**Network logs:**
- Tap "View Logs" in the app toolbar to see the captured API request
- Or open Pulse Pro on your Mac for real-time remote logging

**Chisel at breakpoints:**
- Add a breakpoint in `PostAPIServiceImpl.fetchPosts`
- When hit, run `(lldb) pviews` in the console to inspect the view hierarchy

## Code walkthrough

**PostListViewModel** — `@Observable` with enum-driven state:
```swift
@Observable
@MainActor
final class PostListViewModel {
    enum ViewState: Equatable {
        case idle, loading, loaded, empty, error(String)
    }

    private(set) var state: ViewState = .idle
    private(set) var posts: [Post] = []

    init(repository: PostRepository = PostRepositoryImpl()) { ... }
}
```

**PostListView** — `@Bindable` for Observation, `@ObserveInjection` for hot reload:
```swift
struct PostListView: View {
    @Bindable var viewModel: PostListViewModel
    @ObserveInjection var inject

    var body: some View {
        content
            .enableInjection()
            .task { viewModel.loadPosts() }
    }

    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loaded: List(viewModel.posts) { ... }
        case .error(let message): ErrorView(message: message, retry: viewModel.loadPosts)
        ...
        }
    }
}
```

**PostRepository** — protocol + implementation:
```swift
protocol PostRepository {
    func fetchPosts() async throws -> [Post]
}

struct PostRepositoryImpl: PostRepository {
    private let service: PostAPIService = PostAPIServiceImpl()
    func fetchPosts() async throws -> [Post] { try await service.fetchPosts() }
}
```

## Layout

```
SwiftDevToolsDemo/
├── README.md                          # This file
└── SwiftDevToolsDemo/
    ├── SwiftDevToolsDemoApp.swift     # @main + SwiftDevTools.enable()
    ├── PostListView.swift             # View + @Bindable + @ObserveInjection
    ├── PostListViewModel.swift        # @Observable ViewModel + enum ViewState
    ├── PostRepository.swift           # Protocol + Impl (injected)
    ├── PostAPIService.swift           # Protocol + Impl (URLSession)
    └── Post.swift                     # Model
```

## Key patterns

- **Observation framework**: `@Observable` macro on ViewModel, `@Bindable` in view — no `@Published` or `@StateObject`
- **MVI**: View binds to ViewModel, ViewModel holds enum ViewState
- **Protocol injection**: `PostRepository` protocol, `PostRepositoryImpl` injected via init
- **Enum ViewState**: `.idle`, `.loading`, `.loaded`, `.empty`, `.error(String)` — exhaustive switching in view
- **Debug-only**: `#if DEBUG` around dev tool calls; `SwiftDevTools.enable()` is a no-op in Release
- **Inject hot reload**: `@ObserveInjection var inject` + `.enableInjection()` on each view you iterate on
