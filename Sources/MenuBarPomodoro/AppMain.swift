import AppKit

@main
struct MenuBarPomodoroApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = PomodoroAppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
