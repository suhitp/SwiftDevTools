# iOSDevTools

One package + one script to speed up daily iOS development: hot reload, network logs, and debugger helpers — all Debug-only, zero Release footprint.

## What you get

| Tool | What it does | How it ships |
|------|--------------|--------------|
| **Inject** | SwiftUI/UIKit hot reload — save and see, no rebuild | SPM via `DevTools`, no-op in Release |
| **Pulse** | In-app network + log console (shake or `DebugConsoleButton`) | SPM via `DevTools`, Debug only |
| **Chisel** | LLDB superpowers: `pviews`, `pvc`, `border`, `visualize` | `ios-dev-bootstrap.sh` → `~/.lldbinit` |
| **xcbeautify / swiftlint** | Readable build output, lint | `ios-dev-bootstrap.sh` via Homebrew |
| **simslim** | Slim sims 4 GB → ~1 GB RAM each | `ios-dev-bootstrap.sh` via Homebrew |

## Machine setup (once per Mac)

```bash
./Scripts/ios-dev-bootstrap.sh
```

Installs CLI tools, wires Chisel into LLDB, and tells you which GUI apps (InjectionNext, Proxyman, RocketSim) are missing. Safe to re-run.

## Project setup (once per app)

1. **Add the package.** Xcode → File → Add Package → this repo URL → `DevTools` on your app target. (SPM projects: add `.package(url: "<this-repo>", from: "0.1.0")` + `.product(name: "DevTools", package: "iOSDevTools")`.)
2. **Debug linker flags for Inject.** Base your Debug configuration on `Config/DevTools-Debug.xcconfig`, or set manually: `OTHER_LDFLAGS += -Xlinker -interposable`, user-defined `EMIT_FRONTEND_COMMAND_LINES = YES`.
3. **Enable logging.** In your `@main` App init:
   ```swift
   import DevTools

   init() {
       DevTools.enable() // no-op in Release
   }
   ```
4. **Hot reload a view.** Add two lines per SwiftUI view you iterate on:
   ```swift
   import Inject // @_exported via DevTools, usually not even needed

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

- `Package.swift` / `Sources/DevTools` — the SPM wrapper (Inject + Pulse behind `#if DEBUG`)
- `Config/DevTools-Debug.xcconfig` — Debug-only linker settings for Inject
- `Scripts/ios-dev-bootstrap.sh` — machine setup (idempotent)
- `Docs/` — deeper guides
