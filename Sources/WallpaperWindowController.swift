import Foundation
import AppKit
import WebKit

/// Custom borderless window that allows keyboard focus and mouse events when in interactive mode
public final class WallpaperWindow: NSWindow {
    public var allowBecomeKey: Bool = false

    public override var canBecomeKey: Bool {
        return allowBecomeKey
    }

    public override var canBecomeMain: Bool {
        return allowBecomeKey
    }

    public override var acceptsFirstResponder: Bool {
        return allowBecomeKey
    }
}

/// Manages wallpaper rendering for an individual physical display
public final class SingleDisplayWallpaperController: NSObject, WKNavigationDelegate, WKUIDelegate {
    public let displayID: String
    public private(set) var screen: NSScreen
    public private(set) var window: WallpaperWindow!
    public private(set) var webView: WKWebView!

    public var screenName: String {
        return screen.localizedName
    }

    public var isInteractive: Bool = false {
        didSet {
            if isInteractive {
                // Elevate window level to normal and activate app so WKWebView captures all clicks, drags, scroll, and keyboard events
                window.level = .normal
                window.ignoresMouseEvents = false
                window.allowBecomeKey = true
                NSApp.activate(ignoringOtherApps: true)
                window.makeKeyAndOrderFront(nil)
                window.makeFirstResponder(webView)
            } else {
                // Pin back to desktop window level and pass through clicks to Finder desktop icons
                window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
                window.ignoresMouseEvents = true
                window.allowBecomeKey = false
                window.orderFrontRegardless()
            }
            print("[Webpaper] Display '\(screenName)' mouse mode: \(isInteractive ? "INTERACTIVE" : "CLICK-THROUGH")")
        }
    }

    public var isPaused: Bool = false {
        didSet {
            if isPaused {
                sendPauseSignal()
            } else {
                sendResumeSignal()
            }
        }
    }

    public init(screen: NSScreen) {
        self.screen = screen
        let directID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID ?? 0
        self.displayID = String(directID)
        super.init()

        setupWindow()
        setupWebView()
        loadWallpaper()
    }

    private func calculateContentFrame(for screen: NSScreen) -> NSRect {
        var menuBarHeight: CGFloat = 24.0

        if #available(macOS 12.0, *) {
            let safeAreaTop = screen.safeAreaInsets.top
            if safeAreaTop > 0 {
                menuBarHeight = safeAreaTop
            } else {
                let diff = screen.frame.maxY - screen.visibleFrame.maxY
                if diff > 0 {
                    menuBarHeight = diff
                }
            }
        } else {
            let diff = screen.frame.maxY - screen.visibleFrame.maxY
            if diff > 0 {
                menuBarHeight = diff
            }
        }

        return NSRect(
            x: screen.frame.origin.x,
            y: screen.frame.origin.y,
            width: screen.frame.width,
            height: max(100, screen.frame.height - menuBarHeight)
        )
    }

    private func setupWindow() {
        let contentFrame = calculateContentFrame(for: screen)

        window = WallpaperWindow(
            contentRect: contentFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        // Desktop window level (sits on desktop background layer)
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))

        // Window behavior flags
        window.collectionBehavior = [
            .canJoinAllSpaces,
            .stationary,
            .ignoresCycle,
            .fullScreenAuxiliary
        ]

        // Appearance
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.canHide = false
        window.hidesOnDeactivate = false
        window.acceptsMouseMovedEvents = true

        // Default click-through
        window.ignoresMouseEvents = true
        window.allowBecomeKey = false

        window.orderFrontRegardless()
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        let prefs = WKPreferences()

        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences = prefs
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        webView = WKWebView(frame: window.contentView?.bounds ?? .zero, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        webView.uiDelegate = self

        #if DEBUG
        if #available(macOS 13.3, *) {
            webView.isInspectable = true
        }
        #endif

        // Transparent background
        webView.underPageBackgroundColor = .clear
        webView.setValue(false, forKey: "drawsBackground")

        window.contentView = webView
    }

    public func updateScreen(_ newScreen: NSScreen) {
        self.screen = newScreen
        let contentFrame = calculateContentFrame(for: newScreen)
        window.setFrame(contentFrame, display: true)
        webView.frame = window.contentView?.bounds ?? contentFrame
    }

    public func loadWallpaper() {
        let manager = WallpaperManager.shared
        let source = manager.sourceForDisplay(displayID: displayID)

        switch source {
        case .localFile:
            manager.ensureWallpaperDirectoryExists()
            let fileURL = manager.userWallpaperIndexURL
            let dirURL = manager.userWallpaperDirectoryURL
            print("[Webpaper] Display '\(screenName)' loading local wallpaper: \(fileURL.path)")
            webView.loadFileURL(fileURL, allowingReadAccessTo: dirURL)

        case .webURL(let url):
            print("[Webpaper] Display '\(screenName)' loading web URL: \(url.absoluteString)")
            let request = URLRequest(url: url)
            webView.load(request)
        }
    }

    public func loadURL(_ url: URL) {
        WallpaperManager.shared.setCustomURLForDisplay(displayID: displayID, url: url)
        loadWallpaper()
    }

    public func loadLocalTemplate() {
        WallpaperManager.shared.setLocalTemplateForDisplay(displayID: displayID)
        loadWallpaper()
    }

    public func reload() {
        loadWallpaper()
    }

    public func sendPauseSignal() {
        let js = "if (window.__webpaper_pause) { window.__webpaper_pause(); } window.dispatchEvent(new CustomEvent('webpaper-pause'));"
        webView.evaluateJavaScript(js) { _, _ in }
    }

    public func sendResumeSignal() {
        let js = "if (window.__webpaper_resume) { window.__webpaper_resume(); } window.dispatchEvent(new CustomEvent('webpaper-resume'));"
        webView.evaluateJavaScript(js) { _, _ in }
    }

    public func close() {
        window.orderOut(nil)
        window.close()
    }

    // MARK: - WKNavigationDelegate

    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        print("[Webpaper] Display '\(screenName)' loaded wallpaper successfully.")
        if isPaused {
            sendPauseSignal()
        }
    }

    public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(.allow)
    }

    // MARK: - WKUIDelegate

    public func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.request.url != nil {
            webView.load(navigationAction.request)
        }
        return nil
    }
}

/// Coordinates wallpaper instances across all connected monitors
public final class WallpaperWindowController: NSObject {
    public private(set) var displayControllers: [SingleDisplayWallpaperController] = []

    public var isInteractive: Bool = false {
        didSet {
            if isInteractive {
                NSApp.activate(ignoringOtherApps: true)
            }
            for controller in displayControllers {
                controller.isInteractive = isInteractive
            }
        }
    }

    public var isPaused: Bool = false {
        didSet {
            for controller in displayControllers {
                controller.isPaused = isPaused
            }
        }
    }

    public override init() {
        super.init()
        synchronizeDisplays()
        observeScreenChanges()
    }

    public func synchronizeDisplays() {
        let screens = NSScreen.screens
        print("[Webpaper] Synchronizing displays. Found \(screens.count) connected monitor(s).")

        var updatedControllers: [SingleDisplayWallpaperController] = []

        for screen in screens {
            let directID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID ?? 0
            let displayID = String(directID)

            if let existing = displayControllers.first(where: { $0.displayID == displayID }) {
                existing.updateScreen(screen)
                updatedControllers.append(existing)
            } else {
                let newController = SingleDisplayWallpaperController(screen: screen)
                newController.isInteractive = self.isInteractive
                newController.isPaused = self.isPaused
                updatedControllers.append(newController)
            }
        }

        // Close removed controllers
        for old in displayControllers {
            if !updatedControllers.contains(where: { $0.displayID == old.displayID }) {
                print("[Webpaper] Display '\(old.screenName)' disconnected. Removing controller.")
                old.close()
            }
        }

        self.displayControllers = updatedControllers
    }

    public func reloadAll() {
        for controller in displayControllers {
            controller.reload()
        }
    }

    public func sendPauseSignal() {
        for controller in displayControllers {
            controller.sendPauseSignal()
        }
    }

    public func sendResumeSignal() {
        for controller in displayControllers {
            controller.sendResumeSignal()
        }
    }

    public func toggleInteraction() -> Bool {
        isInteractive.toggle()
        return isInteractive
    }

    private func observeScreenChanges() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersDidChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    @objc private func screenParametersDidChange() {
        print("[Webpaper] Screen configuration changed. Updating display controllers...")
        synchronizeDisplays()
    }
}
