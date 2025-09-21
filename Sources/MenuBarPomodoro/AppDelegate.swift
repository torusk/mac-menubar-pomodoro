import AppKit
import Foundation
import AVFoundation

final class PomodoroAppDelegate: NSObject, NSApplicationDelegate {
    enum Phase {
        case idle
        case work
        case rest

        var defaultDuration: Int {
            switch self {
            case .idle, .work:
                return 25 * 60 // 作業時間を変更したい場合はここ（例: 25 * 60）
            case .rest:
                return 5 * 60 // 休憩時間を変更したい場合はここ（例: 5 * 60）
            }
        }

        var label: String {
            switch self {
            case .idle:
                return "待機中"
            case .work:
                return "作業"
            case .rest:
                return "休憩"
            }
        }
    }

    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private var phase: Phase = .idle
    private var remainingSeconds: Int = Phase.idle.defaultDuration

    private lazy var statusMenu: NSMenu = {
        let menu = NSMenu()
        menu.autoenablesItems = false
        infoMenuItem.isEnabled = false
        menu.addItem(infoMenuItem)
        menu.addItem(.separator())
        startMenuItem.target = self
        menu.addItem(startMenuItem)
        resetMenuItem.target = self
        menu.addItem(resetMenuItem)
        let quitItem = NSMenuItem(title: "終了", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = self
        menu.addItem(quitItem)
        return menu
    }()

    private lazy var infoMenuItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private lazy var startMenuItem = NSMenuItem(title: "作業を開始", action: #selector(startWorkFromMenu), keyEquivalent: "")
    private lazy var resetMenuItem = NSMenuItem(title: "リセット", action: #selector(resetFromMenu), keyEquivalent: "")
    private lazy var iconImage: NSImage? = PomodoroAppDelegate.makeIconImage()
    private let soundBank = SoundBank()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        updatePresentation()
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusItemClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.image = iconImage
        button.image?.size = NSSize(width: 18, height: 18) // トマトアイコンの表示サイズ
        button.imagePosition = .imageLeft
        button.font = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        button.toolTip = "左クリック: 開始/リセット、右クリック: メニュー"
        updatePresentation()
    }

    @objc
    private func handleStatusItemClick() {
        guard let event = NSApp.currentEvent else {
            handleLeftClick()
            return
        }

        switch event.type {
        case .rightMouseUp:
            showMenu()
        default:
            handleLeftClick()
        }
    }

    private func handleLeftClick() {
        switch phase {
        case .idle:
            transition(to: .work, shouldStartTimer: true)
        case .work, .rest:
            resetTimer()
        }
    }

    private func showMenu() {
        guard let button = statusItem.button else { return }
        updatePresentation()
        statusMenu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height - 1), in: button)
    }

    private func transition(to newPhase: Phase, shouldStartTimer: Bool) {
        timer?.invalidate()
        timer = nil
        phase = newPhase
        remainingSeconds = newPhase.defaultDuration
        updatePresentation()
        if shouldStartTimer {
            scheduleTimer()
        }
    }

    private func scheduleTimer() {
        let newTimer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.current.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func tick() {
        guard remainingSeconds > 0 else { return }
        remainingSeconds = max(remainingSeconds - 1, 0)
        updatePresentation()
        guard remainingSeconds == 0 else { return }
        playAlarm(for: phase)
        switch phase {
        case .work:
            transition(to: .rest, shouldStartTimer: true)
        case .rest:
            transition(to: .work, shouldStartTimer: true)
        case .idle:
            break
        }
    }

    private func resetTimer() {
        transition(to: .idle, shouldStartTimer: false)
    }

    private func updatePresentation() {
        guard let button = statusItem.button else { return }
        button.title = formattedTime(from: remainingSeconds)
        button.contentTintColor = phase == .rest ? NSColor.systemBlue : nil
        infoMenuItem.title = "状態: \(phase.label) / 残り \(formattedTime(from: remainingSeconds))"
        switch phase {
        case .idle:
            startMenuItem.title = "作業を開始"
            startMenuItem.isEnabled = true
            resetMenuItem.isEnabled = false
        case .work:
            startMenuItem.title = "休憩へ移行"
            startMenuItem.isEnabled = true
            resetMenuItem.isEnabled = true
        case .rest:
            startMenuItem.title = "作業に戻る"
            startMenuItem.isEnabled = true
            resetMenuItem.isEnabled = true
        }
    }

    private func formattedTime(from seconds: Int) -> String {
        let clampedSeconds = max(seconds, 0)
        let minutes = clampedSeconds / 60
        let remaining = clampedSeconds % 60
        return String(format: "%02d:%02d", minutes, remaining)
    }

    private func playAlarm(for finishedPhase: Phase) {
        soundBank.play(for: finishedPhase)
    }

    @objc
    private func startWorkFromMenu() {
        switch phase {
        case .idle:
            transition(to: .work, shouldStartTimer: true)
        case .work:
            transition(to: .rest, shouldStartTimer: true)
        case .rest:
            transition(to: .work, shouldStartTimer: true)
        }
    }

    @objc
    private func resetFromMenu() {
        resetTimer()
    }

    @objc
    private func quitApp() {
        NSApp.terminate(nil)
    }

    private static func makeIconImage() -> NSImage? {
        guard let data = Data(base64Encoded: iconBase64, options: [.ignoreUnknownCharacters]),
              let image = NSImage(data: data) else {
            return nil
        }
        image.isTemplate = true
        return image
    }

    private static let iconBase64 = """
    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
    """
}

private final class SoundBank {
    private let workPlayer: AVAudioPlayer?
    private let restPlayer: AVAudioPlayer?

    init() {
        workPlayer = SoundBank.loadPlayer(named: "focus_end")
        restPlayer = SoundBank.loadPlayer(named: "break_end")
    }

    func play(for finishedPhase: PomodoroAppDelegate.Phase) {
        switch finishedPhase {
        case .work:
            play(player: workPlayer)
        case .rest:
            play(player: restPlayer)
        case .idle:
            break
        }
    }

    private func play(player: AVAudioPlayer?) {
        guard let player else { return }
        player.stop()
        player.currentTime = 0
        player.play()
    }

    private static func loadPlayer(named baseName: String) -> AVAudioPlayer? {
        for candidate in resourceCandidates(for: baseName) {
            do {
                let player = try AVAudioPlayer(contentsOf: candidate)
                player.prepareToPlay()
                return player
            } catch {
                continue
            }
        }
        return nil
    }

    private static func resourceCandidates(for baseName: String) -> [URL] {
        let extensions = ["mp3", "m4a", "caf", "aiff"]
        var urls: [URL] = []

        for ext in extensions {
            if let url = Bundle.module.url(forResource: baseName, withExtension: ext, subdirectory: "Sounds") {
                urls.append(url)
            }
            if let url = Bundle.main.url(forResource: baseName, withExtension: ext, subdirectory: "Sounds") {
                urls.append(url)
            }
            if let url = Bundle.module.url(forResource: "Sounds/\(baseName)", withExtension: ext) {
                urls.append(url)
            }
            if let url = Bundle.main.url(forResource: "Sounds/\(baseName)", withExtension: ext) {
                urls.append(url)
            }
        }

        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        for ext in extensions {
            let inSources = cwd.appendingPathComponent("Sources/MenuBarPomodoro/Resources/Sounds/\(baseName).\(ext)")
            if FileManager.default.fileExists(atPath: inSources.path) {
                urls.append(inSources)
            }
            let flat = cwd.appendingPathComponent("Sounds/\(baseName).\(ext)")
            if FileManager.default.fileExists(atPath: flat.path) {
                urls.append(flat)
            }
        }

        return urls
    }
}
