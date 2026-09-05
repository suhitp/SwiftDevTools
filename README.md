# SwiftDevTools

One package + one script to speed up daily iOS development: hot reload, network logs, and debugger helpers — all Debug-only, zero Release footprint.

## What you get

| Tool | What it does | How it ships |
|------|--------------|--------------|
| **Inject** | SwiftUI/UIKit hot reload — save and see, no rebuild | SPM via `SwiftDevTools`, no-op in Release |
| **Pulse** | In-app network + log console (shake or `DebugConsoleButton`) | SPM via `SwiftDevTools`, Debug only |
| **Chisel** | LLDB superpowers: `pviews`, `pvc`, `border`, `visualize` | `ios-dev-bootstrap.sh` → `~/.lldbinit` |
| **xcbeautify / swiftlint** | Readable build output, lint | `ios-dev-bootstrap.sh` via Homebrew |
| **simslim** | Slim sims 4 GB → ~1 GB RAM each | `ios-dev-bootstrap.sh` via Homebrew |

## Machine setup (once per Mac)

```bash
./Scripts/ios-dev-bootstrap.sh
```

Installs CLI tools, wires Chisel into LLDB, downloads InjectionNext, and tells you which GUI apps (Proxyman, RocketSim) are missing. Safe to re-run.

## Project setup (once per app)

1. **Add the package.** Xcode → File → Add Package → this repo URL → `SwiftDevTools` on your app target. (SPM projects: add `.package(url: "<this-repo>", from: "0.1.0")` + `.product(name: "SwiftDevTools", package: "SwiftDevTools")`.)
2. **Debug linker flags for Inject.** Base your Debug configuration on `Config/DevTools-Debug.xcconfig`, or set manually: `OTHER_LDFLAGS += -Xlinker -interposable`, user-defined `EMIT_FRONTEND_COMMAND_LINES = YES`.
3. **Enable logging.** In your `@main` App init:
   ```swift
   import SwiftDevTools

   init() {
       SwiftDevTools.enable() // no-op in Release
   }
   ```
4. **Hot reload a view.** Add two lines per SwiftUI view you iterate on:
   ```swift
   import Inject // @_exported via SwiftDevTools, usually not even needed

   struct MyView: View {
       @ObserveInjection var inject
       var body: some View {
           Text("Hello")
               .enableInjection()
       }
   }
   ```
   Safe to commit — compiles to nothing in Release.
5. **Log console.** Drop `#if DEBUG DebugConsoleButton() #endif` into a debug menu. Or keep using Proxyman for proxy capture with zero code.

## Daily loop

`Inject` for UI tweaks → `/iOS-preview` for agent verification → RocketSim for captures → Pulse/Proxyman when the API misbehaves.

## Layout

- `Package.swift` / `Sources/SwiftDevTools` — the SPM wrapper (Inject + Pulse behind `#if DEBUG`)
- `Config/DevTools-Debug.xcconfig` — Debug-only linker settings for Inject
- `Scripts/ios-dev-bootstrap.sh` — machine setup (idempotent)
- `Docs/` — deeper guides

## Credits

This project wraps and configures these excellent open source tools — all the heavy lifting is theirs:

- **[Inject](https://github.com/krzysztofzablocki/Inject)** by Krzysztof Zablocki — hot reloading for Swift. No-op in Release, so you can leave it in forever.
- **[InjectionNext](https://github.com/johnno1962/InjectionNext)** by John Holdsworth — the macOS app that powers the injection. Fourth evolution of the original InjectionIII.
- **[Pulse](https://github.com/kean/Pulse)** by Alexander Grebenyuk — network logger and debug console. Native SwiftUI, on-device or via Pulse Pro.
- **[Chisel](https://github.com/facebook/chisel)** by Facebook — LLDB commands that make breakpoints actually useful (`pviews`, `pvc`, `border`, `visualize`).
- **[simslim](https://github.com/MobAI-App/simslim)** by MobAI — strips unused simulator daemons so you can run 4x more sims per Mac.
- **[xcbeautify](https://github.com/co1ncidence/xcbeautify)** — turns noisy xcodebuild output into readable diagnostics.
- **[swiftlint](https://github.com/realm/SwiftLint)** by Realm — Swift linting.
- **[Proxyman](https://proxyman.com/)** — HTTP debugging proxy (optional, GUI).
- **[RocketSim](https://www.rocketsim.app/)** — simulator productivity tools (optional, GUI).

Built and maintained by [Suhit Patil](https://github.com/suhitp).
