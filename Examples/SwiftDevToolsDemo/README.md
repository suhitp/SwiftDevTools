# SwiftDevTools Demo

A minimal SwiftUI app in MVI architecture showing how SwiftDevTools wires into a real project. Built with the Observation framework (iOS 17+) targeting iOS 18.

## What it demonstrates

- **Observation framework** — `@Observable` ViewModel, no `@Published` or `@StateObject`
- **Inject hot reload** — edit any view and save (⌘S), changes appear instantly without rebuilding
- **Pulse network logging** — tap "View Logs" to see the captured API request
- **Protocol-based dependency injection** — `NetworkTransport`, `PostAPIService`, and `PostRepository` are composed with SDK defaults and initializer overrides
- **Enum-driven ViewState** — single source of truth for all view states
- **Debug-only safety** — all dev tools compile to no-ops in Release builds

## Architecture

```
View (PostListView) ──binds──▶ ViewModel (PostListViewModel) ──calls──▶ Repository (PostRepositoryImpl)
        │                              │                                       │
     @State                         @Observable                               │
                                                                     Service (PostAPIServiceImpl)
                                                                      NetworkTransport (SDK-owned, lazy)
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

**Hot reload (Inject):**
1. The demo already has the required Debug-only linker flags (`-Xlinker -interposable`, `EMIT_FRONTEND_COMMAND_LINES = YES`) and `INJECTION_PROJECT_ROOT=$(SRCROOT)` run-scheme variable in `project.yml`
2. Launch `/Applications/InjectionNext.app` from the menu bar
3. Choose **Launch Xcode** from its menu (this re-launches Xcode with injection enabled)
4. Re-open this project in that Xcode instance
5. Run the app, then edit any `.swift` view and press ⌘S — the simulator updates live

**Debug console (Pulse):**
- Tap "View Logs" in the app toolbar to see the captured API request
- Or open Pulse Pro on your Mac for real-time remote logging
- `SwiftDevTools.enable()` is called in `SwiftDevToolsDemoApp.init()`. The API service resolves the SDK-owned lazy `NetworkTransport`, and custom transports or configurations can be injected through its initializer—or configured once with `SwiftDevTools.enable(sessionConfiguration:)`. The view model writes lifecycle messages with `SwiftDevTools.log(...)`. Automatic registration is intentionally not enabled because the demo uses explicit capture.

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

    init(repository: PostRepository) { ... }
}
```

**PostListView** — `@State` for Observation (owns the VM), `@ObserveInjection` for hot reload:
```swift
struct PostListView: View {
    @State private var viewModel: PostListViewModel
    @ObserveInjection var inject

    var body: some View {
        content
            .enableInjection()
            .task { viewModel.loadPosts() }
    }
}
```

**PostAPIService** — SDK network transport with test injection:
```swift
struct PostAPIServiceImpl: PostAPIService {
    private let transport: any NetworkTransport
    init(transport: any NetworkTransport = SwiftDevToolsNetwork.shared) {
        self.transport = transport
    }
}
```

The service can also receive a configuration without creating a URLSession:
```swift
let configuration = URLSessionConfiguration.default
configuration.timeoutIntervalForRequest = 30
let service = PostAPIServiceImpl(configuration: configuration)
```

To use a `URLSession` you already have, wrap it: `URLSessionNetworkTransport(session: session)`.

**PostRepository** — protocol + implementation:
```swift
protocol PostRepository: Sendable {
    func fetchPosts() async throws -> [Post]
}

struct PostRepositoryImpl: PostRepository {
    private let service: PostAPIService
    init(service: PostAPIService = PostAPIServiceImpl()) { self.service = service }
    func fetchPosts() async throws -> [Post] { try await service.fetchPosts() }
}
```

## Layout

```
SwiftDevToolsDemo/
├── README.md                          # This file
└── SwiftDevToolsDemo/
    ├── SwiftDevToolsDemoApp.swift     # @main + SwiftDevTools.enable()
    ├── PostListView.swift             # View + @State + @ObserveInjection
    ├── PostListViewModel.swift        # @Observable ViewModel + enum ViewState
    ├── PostRepository.swift           # Protocol + Impl (injected)
    ├── PostAPIService.swift           # HTTP client + API service
    └── Post.swift                     # Model
```

## Key patterns

- **Observation framework**: `@Observable` macro on ViewModel, `@State` in view — no `@Published` or `@StateObject`
- **MVI**: View binds to ViewModel, ViewModel holds enum ViewState
- **Protocol injection**: `NetworkTransport`, `PostAPIService`, and `PostRepository` support SDK defaults and initializer injection
- **Enum ViewState**: `.idle`, `.loading`, `.loaded`, `.empty`, `.error(String)` — exhaustive switching in view
- **Debug-only**: `#if DEBUG` around dev tool calls; `SwiftDevTools.enable()` does no logging in Release
- **Inject hot reload**: `@ObserveInjection var inject` + `.enableInjection()` on each view you iterate on
