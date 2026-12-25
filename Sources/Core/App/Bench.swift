import SwiftUI
import Cocoa

@MainActor final class BenchClock: ObservableObject {
    @Published var date: Date?
    var timer: Timer?
    func start() {
        date = Date()
        let t = Timer(timeInterval: 1.0 / 30, repeats: true) { _ in MainActor.assumeIsolated { self.date = Date() } }
        RunLoop.main.add(t, forMode: .common); timer = t
    }
}

@MainActor public enum Bench {
    static let clock = BenchClock()
    public static func startClock() { clock.start() }
    static var hideCurtain = false
    nonisolated(unsafe) static var frames = 0
    nonisolated(unsafe) static var curtainFrames = 0
    static func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        _ = withUnsafeMutablePointer(to: &info) { p in
            p.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return Double(info.phys_footprint) / 1048576
    }
    static func cpu() -> Double {
        var u = rusage(); getrusage(RUSAGE_SELF, &u)
        return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6
    }
    /// BENCH = code,night(0/1),mode(full|nocurtain|off|empty),seconds
    public static func run(_ spec: String) {
        let p = spec.split(separator: ",").map(String.init)
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let weather = WeatherManager()
        let settings = OverlaySettings()
        settings.isPreviewing = true
        settings.previewWeatherCode = Int(p[0])
        settings.previewIsNight = p[1] == "1"
        settings.showAurora = p[2] != "off"
        hideCurtain = p[2] == "nocurtain"
        clock.start()
        let retina = p[2] == "retina"
        let screen = NSScreen.main!.frame
        if p[2] == "shot" {
            for (n, c) in [Color(red: 0.12, green: 0.16, blue: 0.22), Color(red: 0.66, green: 0.70, blue: 0.96)].enumerated() {
                let r = ImageRenderer(content: ZStack { c; OverlayView(weatherManager: weather, settings: settings); HStack(spacing: 18) { ForEach(0..<16, id: \.self) { _ in Text("File Edit View").font(.system(size: 13)).foregroundColor(n == 0 ? .white : .black) } } }.frame(width: 1512, height: 37))
                if let i = r.cgImage, let d = NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:]) {
                    var s = Substring(d.base64EncodedString()); var k = 0
                    while !s.isEmpty { print("IMG \(p[0]) \(p[1]) \(n) \(k) \(s.prefix(3000))"); s = s.dropFirst(3000); k += 1 }
                }
            }
            return
        }
        let w = NSWindow(contentRect: NSRect(x: 0, y: screen.height - (retina ? 74 : 37), width: retina ? 3024 : 1512, height: retina ? 74 : 37), styleMask: .borderless, backing: .buffered, defer: false)
        w.isOpaque = false; w.backgroundColor = .clear; w.hasShadow = false
        w.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue - 1)
        if p[2] != "empty" { w.contentView = NSHostingView(rootView: OverlayView(weatherManager: weather, settings: settings)) }
        w.orderFrontRegardless()
        let total = Double(p[3])!
        var c0 = 0.0; var t0 = Date(); var m0 = 0.0; var peak = 0.0
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { frames = 0; curtainFrames = 0; c0 = cpu(); t0 = Date(); m0 = footprintMB() }
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in MainActor.assumeIsolated { peak = max(peak, footprintMB()) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4 + total) {
            print(String(format: "RES %@ start=%.1f end=%.1f peak=%.1f MB cpu=%.2f%% fps=%.1f curtain=%.1f vis=%d scale=%.0f", spec, m0, footprintMB(), peak, (cpu() - c0) / Date().timeIntervalSince(t0) * 100, Double(frames) / Date().timeIntervalSince(t0), Double(curtainFrames) / Date().timeIntervalSince(t0), w.occlusionState.contains(.visible) ? 1 : 0, w.backingScaleFactor))
            exit(0)
        }
        app.run()
    }
}
