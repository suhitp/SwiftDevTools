# SwiftDevTools

> One package + one script to speed up daily iOS development: hot reload, network logs, and debugger helpers. Hot reload and logging run in Debug builds only. The Pulse libraries are still linked into Release builds.

## What you get

| Tool | What it does | Ships as |
|------|--------------|----------|
| **Inject** | SwiftUI/UIKit hot reload — save code, see changes instantly, no rebuild | SPM library in this package |
| **Pulse** | In-app network + log console — tap a button to inspect requests | SPM library in this package |
| **InjectionNext** | macOS menu-bar app that powers the hot reload injection | Downloaded by bootstrap script |
| **Chisel** | LLDB superpowers: `pviews`, `pvc`, `border`, `visualize` | Wired into `~/.lldbinit` |
| **xcbeautify** | Turns noisy `xcodebuild` output into readable diagnostics | Homebrew |
| **swiftlint** | Swift linting | Homebrew |
| **simslim** | Strips unused simulator daemons — run 4x more sims per Mac (4 GB → ~1 GB each) | Homebrew tap |

---

## Quick start

### 1. Machine setup (once per Mac)

```bash
git clone https://github.com/suhitp/SwiftDevTools.git
cd SwiftDevTools
./Scripts/ios-dev-bootstrap.sh
```

The script is **idempotent** — safe to re-run. It installs CLI tools, wires Chisel into LLDB, downloads InjectionNext to `/Applications`.

### 2. Project setup (once per app)

#### Add the package

**Xcode:** File → Add Package Dependencies → `https://github.com/suhitp/SwiftDevTools.git` → add `SwiftDevTools` to your app target.

**SPM `Package.swift`:**
```swift
dependencies: [
    .package(url: "https://github.com/suhitp/SwiftDevTools.git", from: "0.3.0")
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "SwiftDevTools", package: "SwiftDevTools")
    ])
]
```

#### Configure Debug-only linker settings (for Inject hot reload)

**Option A — xcconfig (recommended):**  
Xcode → Project → Info → Configurations → Debug → set to `DevTools-Debug.xcconfig` (included in this repo).

**Option B — manual:** In your target's Build Settings (Debug only):
- `Other Linker Flags` → add `-Xlinker -interposable`
- Add user-defined setting `EMIT_FRONTEND_COMMAND_LINES = YES`

#### Enable logging and hot reload

In your `@main` App struct:

```swift
import SwiftDevTools

@main
struct MyApp: App {
    init() {
        SwiftDevTools.enable() // logging is Debug-only — safe to commit
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

---

## Using each tool

### Inject — hot reload

Add two lines per view you iterate on. **Safe to commit** — compiles to nothing in Release.

```swift
import SwiftDevTools // @_exported import Inject, so you rarely need this directly

struct ProfileView: View {
    @ObserveInjection var inject  // 1. add this property

    var body: some View {
        VStack {
            Text("Hello")
            Button("Tap") { }
        }
        .enableInjection()  // 2. add this modifier
    }
}
```

Now save the file (⌘S) and the simulator updates instantly — no rebuild, no re-launch, no re-navigation.

**Optional animation:**
```swift
import Inject
InjectConfiguration.animation = .interactiveSpring()
```

**UIKit:** wrap with `Inject.ViewHost(yourView)` or `Inject.ViewControllerHost(yourVC)` at the call site instead of modifying the view itself.

### Pulse — network + logs

`SwiftDevTools.enable()` initializes Pulse and configures the SDK-owned default network client. This is the safe default for services that use the SDK client:

```swift
let client = SwiftDevToolsNetwork.shared
let (data, response) = try await client.data(from: url)
```

To customize the session without constructing it yourself:

```swift
let configuration = URLSessionConfiguration.default
configuration.timeoutIntervalForRequest = 30
SwiftDevTools.enable(sessionConfiguration: configuration)
```

If a third-party networking library owns the session and cannot expose it, use automatic registration instead:

```swift
SwiftDevTools.enable(networkLogging: .automatic)
```

Choose one mode for the process. Automatic registration swizzles Foundation's URLSession initializer, while `URLSessionNetworkClient` uses Pulse's explicit proxy without swizzling.

`Authorization`, `Proxy-Authorization`, `Cookie` and `Set-Cookie` values are redacted in logs. Pass `redactedHeaders:` to `enable` to change this.

Store app messages with `SwiftDevTools.log("message")`. Two ways to view the captured data:

**On-device console:**
```swift
import SwiftDevTools

struct DebugMenu: View {
    var body: some View {
        #if DEBUG
        DebugConsoleButton() // tap to open
        #endif
    }
}
```

**Pulse Pro (Mac app):** real-time remote logging over WiFi. Download from [pulselogger.com](https://pulselogger.com).

Automatic registration records responses only for delegate-based tasks; `async` and completion-handler calls made by other code stay pending. Use `URLSessionNetworkClient` for reliable capture. Do not enable both modes in the same process.

### InjectionNext — hot reload backend

After the bootstrap script downloads it:
1. Launch `/Applications/InjectionNext.app` from the menu bar
2. Choose **Launch Xcode** from its menu (this re-launches Xcode with injection enabled)
3. Select your workspace in InjectionNext — you'll see `💉 InjectionNext connected` in its log
4. Build and run your app normally — now ⌘S in any `.swift` file hot-reloads

### Chisel — LLDB at breakpoints

After bootstrap, restart Xcode. At any breakpoint:

```lldb
(lldb) pviews            # print full view hierarchy
(lldb) pvc               # print view controller hierarchy
(lldb) fv TableView      # find views matching regex
(lldb) border <view> -c red   # highlight a view in red (live, no continue needed)
(lldb) hide <view>       # hide a view to see what's behind it
(lldb) visualize <image> # open UIImage in Preview.app
(lldb) bmessage <selector>   # symbolic breakpoint on any selector in hierarchy
(lldb) presponder <view>     # print responder chain
```

Run `(lldb) help` to see all available Chisel commands.

### simslim — run more simulators

```bash
# Slim all booted simulators (4 GB → ~1 GB each)
xcrun simctl list devices booted | grep -oE '[0-9A-F-]{36}' | xargs -I{} simslim on {}

# Keep push notifications working:
simslim on <udid> --except store
```

---

## Daily development loop

1. **UI tweaks** → Inject (save and see, no rebuild)
2. **Verify with agent** → `/iOS-preview <Scheme>` (build, launch, screenshot)
3. **Captures / deep links** → RocketSim
4. **API debugging** → Pulse (in-app) or Proxyman (proxy)
5. **Layout mystery** → Chisel's `pviews` + `border` at a breakpoint
6. **Many sims** → simslim

---

## Example: full SwiftUI app setup

```swift
import SwiftDevTools
import Inject

@main
struct CrewCenterApp: App {
    init() {
        SwiftDevTools.enable()
        InjectConfiguration.animation = .interactiveSpring()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @ObserveInjection var inject

    var body: some View {
        NavigationStack {
            DashboardView()
        }
        .enableInjection()
        #if DEBUG
        .overlay(alignment: .topTrailing) {
            DebugConsoleButton()
                .padding()
        }
        #endif
    }
}
```

---

## Layout

```
SwiftDevTools/
├── Package.swift              # SPM package definition
├── Sources/
│   └── SwiftDevTools/
│       ├── SwiftDevTools.swift   # enable, log, DebugConsoleButton
│       └── NetworkClient.swift   # NetworkClient and Pulse logging
├── Tests/                        # Package tests
├── Examples/SwiftDevToolsDemo/   # Demo app
├── Config/
│   └── DevTools-Debug.xcconfig   # Inject linker settings
├── Scripts/
│   ├── ios-dev-bootstrap.sh      # One-time machine setup
│   └── verify.sh                 # Tests and demo builds
├── AGENTS.md                  # Instructions for coding agents
├── CHANGELOG.md
├── LICENSE                     # MIT
└── README.md                   # This file
```

---

## Credits

This project wraps and configures these excellent open source tools — all the heavy lifting is theirs:

| Project | Author | What it does |
|---------|--------|--------------|
| [Inject](https://github.com/krzysztofzablocki/Inject) | Krzysztof Zablocki | Hot reloading API for Swift |
| [InjectionNext](https://github.com/johnno1962/InjectionNext) | John Holdsworth | macOS app powering the injection |
| [Pulse](https://github.com/kean/Pulse) | Alexander Grebenyuk | Network logger + debug console |
| [Chisel](https://github.com/meta/chisel) | Facebook | LLDB commands for iOS debugging |
| [simslim](https://github.com/MobAI-App/simslim) | MobAI | Simulator memory optimization |
| [xcbeautify](https://github.com/co1ncidence/xcbeautify) | Co1ncidence | Readable xcodebuild output |
| [swiftlint](https://github.com/realm/SwiftLint) | Realm | Swift linting |
| [Proxyman](https://proxyman.com/) | Proxyman LLC | HTTP debugging proxy (optional) |
| [RocketSim](https://www.rocketsim.app/) | Antoine van der Lee | Simulator productivity (optional) |

Built and maintained by [Suhit Patil](https://github.com/suhitp).

## License

MIT — see [LICENSE](LICENSE).
