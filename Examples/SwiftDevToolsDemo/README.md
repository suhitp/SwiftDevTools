# SwiftDevTools Demo

A minimal SwiftUI app showing how SwiftDevTools wires into a real project.

## What it demonstrates

- **Inject hot reload** — edit any view and save (⌘S), changes appear instantly on the simulator without rebuilding
- **Pulse network logging** — tap "View Logs" in the top-right to see the JSONPlaceholder API request/response
- **Debug-only safety** — all dev tools compile to no-ops in Release builds

## Run it

1. Create a new iOS App project in Xcode (SwiftUI, iOS 16+)
2. Add SwiftDevTools: File → Add Package Dependencies → `https://github.com/suhitp/SwiftDevTools.git`
3. Replace the generated files with the ones in this folder:
   - `SwiftDevToolsDemoApp.swift` → replaces `App.swift`
   - `ContentView.swift` → replaces `ContentView.swift`
   - `Post.swift` → new file
4. Delete the generated `Info.plist` entry (the demo's Info.plist is optional)
5. Build and run (⌘R) on any iOS Simulator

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
- Add a breakpoint in `PostService.fetchPosts`
- When hit, run `(lldb) pviews` in the console to inspect the view hierarchy

## Layout

```
SwiftDevToolsDemo/
├── README.md                    # This file
└── SwiftDevToolsDemo/
    ├── SwiftDevToolsDemoApp.swift   # @main entry point + SwiftDevTools.enable()
    ├── ContentView.swift            # List with @ObserveInjection + .enableInjection()
    ├── Post.swift                   # Model + URLSession fetch (logged by Pulse)
    └── Info.plist
```

## Code walkthrough

**SwiftDevToolsDemoApp.swift** — the entry point:
```swift
import SwiftUI
import SwiftDevTools

@main
struct SwiftDevToolsDemoApp: App {
    init() {
        SwiftDevTools.enable() // no-op in Release — safe to commit
        InjectConfiguration.animation = .interactiveSpring()
    }
    // ...
}
```

**ContentView.swift** — each view you iterate on gets two lines:
```swift
struct ContentView: View {
    @ObserveInjection var inject  // ← add this

    var body: some View {
        VStack { /* ... */ }
            .enableInjection()  // ← add this
    }
}
```

**Post.swift** — Pulse automatically captures any `URLSession` request:
```swift
let (data, _) = try await URLSession.shared.data(from: url) // logged automatically
```
