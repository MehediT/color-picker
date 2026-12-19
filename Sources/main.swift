import AppKit

@main
@MainActor
enum ColorPickerApp {
    static func main() {
        let app = NSApplication.shared
        // Accessory policy prevents switching Spaces when launched over fullscreen apps.
        app.setActivationPolicy(.accessory)

        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
