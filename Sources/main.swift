import Cocoa
import WeatherOverlayCore

if let spec = ProcessInfo.processInfo.environment["BENCH"] {
    MainActor.assumeIsolated { Bench.run(spec) }
    exit(0)
}

let delegate = MainActor.assumeIsolated { AppDelegate() }
let app = NSApplication.shared
app.delegate = delegate
app.run()
