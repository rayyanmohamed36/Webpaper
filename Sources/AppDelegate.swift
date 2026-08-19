import Foundation
import AppKit

public final class AppDelegate: NSObject, NSApplicationDelegate {
    public var windowController: WallpaperWindowController?
    public var statusMenuController: StatusMenuController?

    private var userManuallyPaused: Bool = false
    private var isSystemPaused: Bool = false

    public func applicationDidFinishLaunching(_ notification: Notification) {
        print("[Webpaper] Application started.")

        // 1. Initialize Multi-Display Window Controller
        let wc = WallpaperWindowController()
        self.windowController = wc

        // 2. Initialize Status Bar Menu
        self.statusMenuController = StatusMenuController(windowController: wc)

        // 3. Register System Observers for Sleep, Lock, and Power Saving
        registerSystemObservers()
    }

    public func applicationWillTerminate(_ notification: Notification) {
        print("[Webpaper] Application terminating...")
        windowController?.sendPauseSignal()
    }

    // MARK: - System Observers

    private func registerSystemObservers() {
        let wsCenter = NSWorkspace.shared.notificationCenter
        let distCenter = DistributedNotificationCenter.default()
        let localCenter = NotificationCenter.default

        // 1. System Sleep & Wake
        wsCenter.addObserver(
            self,
            selector: #selector(systemWillSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )
        wsCenter.addObserver(
            self,
            selector: #selector(systemDidWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )

        // 2. Displays Sleep & Wake
        wsCenter.addObserver(
            self,
            selector: #selector(screensDidSleep),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        wsCenter.addObserver(
            self,
            selector: #selector(screensDidWake),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )

        // 3. Screen Lock & Unlock (macOS Distributed Notifications)
        distCenter.addObserver(
            self,
            selector: #selector(screenDidLock),
            name: NSNotification.Name("com.apple.screenIsLocked"),
            object: nil
        )
        distCenter.addObserver(
            self,
            selector: #selector(screenDidUnlock),
            name: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )

        // 4. Low Power Mode / Power State Changes
        localCenter.addObserver(
            self,
            selector: #selector(powerStateDidChange),
            name: NSNotification.Name.NSProcessInfoPowerStateDidChange,
            object: nil
        )

        // 5. Window Occlusion
        localCenter.addObserver(
            self,
            selector: #selector(windowOcclusionDidChange(_:)),
            name: NSWindow.didChangeOcclusionStateNotification,
            object: nil
        )
    }

    // MARK: - Notification Handlers

    @objc private func systemWillSleep() {
        print("[Webpaper] System will sleep. Pausing wallpapers.")
        applySystemPause(true)
    }

    @objc private func systemDidWake() {
        print("[Webpaper] System did wake. Resuming wallpapers.")
        applySystemPause(false)
    }

    @objc private func screensDidSleep() {
        print("[Webpaper] Screens went to sleep. Pausing wallpapers.")
        applySystemPause(true)
    }

    @objc private func screensDidWake() {
        print("[Webpaper] Screens woke up. Resuming wallpapers.")
        applySystemPause(false)
    }

    @objc private func screenDidLock() {
        print("[Webpaper] Screen locked. Pausing wallpapers.")
        applySystemPause(true)
    }

    @objc private func screenDidUnlock() {
        print("[Webpaper] Screen unlocked. Resuming wallpapers.")
        applySystemPause(false)
    }

    @objc private func powerStateDidChange() {
        if ProcessInfo.processInfo.isLowPowerModeEnabled {
            print("[Webpaper] Low Power Mode activated.")
        }
    }

    @objc private func windowOcclusionDidChange(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              let wc = windowController else { return }

        // Find corresponding display controller if it's one of our wallpaper windows
        if let displayController = wc.displayControllers.first(where: { $0.window === window }) {
            let isVisible = window.occlusionState.contains(.visible)
            if !isVisible {
                print("[Webpaper] Display '\(displayController.screenName)' is occluded. Pausing animation.")
                displayController.sendPauseSignal()
            } else {
                print("[Webpaper] Display '\(displayController.screenName)' is visible. Resuming animation.")
                if !wc.isPaused {
                    displayController.sendResumeSignal()
                }
            }
        }
    }

    private func applySystemPause(_ pause: Bool) {
        isSystemPaused = pause
        guard let wc = windowController else { return }

        // If user manually paused, don't auto-resume on wake
        if !pause && userManuallyPaused {
            return
        }

        wc.isPaused = pause
    }
}
