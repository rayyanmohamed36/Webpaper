import Foundation
import AppKit

public final class StatusMenuController: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!

    private weak var windowController: WallpaperWindowController?

    public init(windowController: WallpaperWindowController) {
        self.windowController = windowController
        super.init()
        setupStatusItem()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            if #available(macOS 11.0, *) {
                let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
                let image = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "Webpaper")?.withSymbolConfiguration(config)
                image?.isTemplate = true
                button.image = image ?? createFallbackIcon()
            } else {
                button.image = createFallbackIcon()
            }
            button.toolTip = "Webpaper Multi-Display Wallpaper"
        }

        menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        rebuildMenu()
    }

    private func createFallbackIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()
        let path = NSBezierPath(ovalIn: NSRect(x: 3, y: 3, width: 12, height: 12))
        NSColor.labelColor.setStroke()
        path.lineWidth = 1.5
        path.stroke()
        image.unlockFocus()
        image.isTemplate = true
        return image
    }

    public func rebuildMenu() {
        menu.removeAllItems()
        guard let wc = windowController else { return }

        let displays = wc.displayControllers

        // 1. App Title
        let titleItem = NSMenuItem(title: "Webpaper 1.0", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        menu.addItem(NSMenuItem.separator())

        // 2. Global Mouse Interaction Toggle
        let interactionItem = NSMenuItem(
            title: "Mouse Interaction (All Displays)",
            action: #selector(toggleGlobalInteractionClicked),
            keyEquivalent: "i"
        )
        interactionItem.target = self
        interactionItem.state = wc.isInteractive ? .on : .off
        menu.addItem(interactionItem)

        // 3. Global Pause / Resume Toggle
        let pauseItem = NSMenuItem(
            title: wc.isPaused ? "Resume Animations" : "Pause Animations",
            action: #selector(toggleGlobalPauseClicked),
            keyEquivalent: "p"
        )
        pauseItem.target = self
        pauseItem.state = wc.isPaused ? .on : .off
        menu.addItem(pauseItem)

        // 4. Reload All
        let reloadAllItem = NSMenuItem(
            title: "Reload All Displays",
            action: #selector(reloadAllClicked),
            keyEquivalent: "r"
        )
        reloadAllItem.target = self
        menu.addItem(reloadAllItem)

        menu.addItem(NSMenuItem.separator())

        // 5. Displays Section
        let displaysHeader = NSMenuItem(
            title: "Displays (\(displays.count) Connected):",
            action: nil,
            keyEquivalent: ""
        )
        displaysHeader.isEnabled = false
        menu.addItem(displaysHeader)

        if displays.count <= 1, let single = displays.first {
            // Single display layout directly in main menu
            let source = WallpaperManager.shared.sourceForDisplay(displayID: single.displayID)

            let localItem = NSMenuItem(
                title: "  • Local Template (index.html)",
                action: #selector(singleDisplaySetLocalClicked(_:)),
                keyEquivalent: "l"
            )
            localItem.target = self
            localItem.representedObject = single
            localItem.state = (source == .localFile) ? .on : .off
            menu.addItem(localItem)

            let urlTitle: String
            switch source {
            case .localFile:
                urlTitle = "  • Set Web URL..."
            case .webURL(let url):
                let host = url.host ?? url.absoluteString
                urlTitle = "  • Web URL: \(host)"
            }

            let urlItem = NSMenuItem(
                title: urlTitle,
                action: #selector(singleDisplaySetURLClicked(_:)),
                keyEquivalent: "u"
            )
            urlItem.target = self
            urlItem.representedObject = single
            urlItem.state = (source != .localFile) ? .on : .off
            menu.addItem(urlItem)
        } else {
            // Multi-display submenus
            for (index, controller) in displays.enumerated() {
                let displaySubmenu = NSMenu()
                let source = WallpaperManager.shared.sourceForDisplay(displayID: controller.displayID)

                // Submenu: Local option
                let localItem = NSMenuItem(
                    title: "Local Template (index.html)",
                    action: #selector(singleDisplaySetLocalClicked(_:)),
                    keyEquivalent: ""
                )
                localItem.target = self
                localItem.representedObject = controller
                localItem.state = (source == .localFile) ? .on : .off
                displaySubmenu.addItem(localItem)

                // Submenu: URL option
                let urlTitle: String
                switch source {
                case .localFile:
                    urlTitle = "Set Web URL..."
                case .webURL(let url):
                    let host = url.host ?? url.absoluteString
                    urlTitle = "Change URL (\(host))..."
                }
                let urlItem = NSMenuItem(
                    title: urlTitle,
                    action: #selector(singleDisplaySetURLClicked(_:)),
                    keyEquivalent: ""
                )
                urlItem.target = self
                urlItem.representedObject = controller
                urlItem.state = (source != .localFile) ? .on : .off
                displaySubmenu.addItem(urlItem)

                displaySubmenu.addItem(NSMenuItem.separator())

                // Submenu: Interaction toggle for this screen
                let screenInteractionItem = NSMenuItem(
                    title: "Mouse Interaction",
                    action: #selector(toggleScreenInteractionClicked(_:)),
                    keyEquivalent: ""
                )
                screenInteractionItem.target = self
                screenInteractionItem.representedObject = controller
                screenInteractionItem.state = controller.isInteractive ? .on : .off
                displaySubmenu.addItem(screenInteractionItem)

                // Submenu: Reload this display
                let screenReloadItem = NSMenuItem(
                    title: "Reload This Display",
                    action: #selector(reloadScreenClicked(_:)),
                    keyEquivalent: ""
                )
                screenReloadItem.target = self
                screenReloadItem.representedObject = controller
                displaySubmenu.addItem(screenReloadItem)

                // Main menu item for this display
                let screenTitle = "🖥️ Display \(index + 1): \(controller.screenName)"
                let screenMenuItem = NSMenuItem(title: screenTitle, action: nil, keyEquivalent: "")
                screenMenuItem.submenu = displaySubmenu
                menu.addItem(screenMenuItem)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // 6. Open Wallpaper Folder
        let openFolderItem = NSMenuItem(
            title: "Open Wallpaper Folder...",
            action: #selector(openFolderClicked),
            keyEquivalent: "o"
        )
        openFolderItem.target = self
        menu.addItem(openFolderItem)

        menu.addItem(NSMenuItem.separator())

        // 7. Quit
        let quitItem = NSMenuItem(
            title: "Quit Webpaper",
            action: #selector(quitClicked),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Actions

    @objc private func toggleGlobalInteractionClicked() {
        guard let wc = windowController else { return }
        _ = wc.toggleInteraction()
        rebuildMenu()
    }

    @objc private func toggleGlobalPauseClicked() {
        guard let wc = windowController else { return }
        wc.isPaused.toggle()
        rebuildMenu()
    }

    @objc private func reloadAllClicked() {
        windowController?.reloadAll()
    }

    @objc private func singleDisplaySetLocalClicked(_ sender: NSMenuItem) {
        guard let controller = sender.representedObject as? SingleDisplayWallpaperController else { return }
        controller.loadLocalTemplate()
        rebuildMenu()
    }

    @objc private func singleDisplaySetURLClicked(_ sender: NSMenuItem) {
        guard let controller = sender.representedObject as? SingleDisplayWallpaperController else { return }
        showURLInputDialog(for: controller)
    }

    @objc private func toggleScreenInteractionClicked(_ sender: NSMenuItem) {
        guard let controller = sender.representedObject as? SingleDisplayWallpaperController else { return }
        controller.isInteractive.toggle()
        rebuildMenu()
    }

    @objc private func reloadScreenClicked(_ sender: NSMenuItem) {
        guard let controller = sender.representedObject as? SingleDisplayWallpaperController else { return }
        controller.reload()
    }

    @objc private func openFolderClicked() {
        WallpaperManager.shared.openInFinder()
    }

    @objc private func quitClicked() {
        print("[Webpaper] Quitting application.")
        NSApp.terminate(nil)
    }

    // MARK: - URL Input Dialog

    private func showURLInputDialog(for controller: SingleDisplayWallpaperController) {
        let alert = NSAlert()
        alert.messageText = "Set Wallpaper URL for \(controller.screenName)"
        alert.informativeText = "Enter any interactive website or local server URL (e.g. https://threejs.org, http://localhost:3000):"
        alert.alertStyle = .informational

        alert.addButton(withTitle: "Load URL")
        alert.addButton(withTitle: "Cancel")

        let currentURL = WallpaperManager.shared.customURLStringForDisplay(displayID: controller.displayID) ?? "https://"
        let inputField = NSTextField(frame: NSRect(x: 0, y: 0, width: 360, height: 24))
        inputField.stringValue = currentURL
        inputField.placeholderString = "https://example.com"
        alert.accessoryView = inputField

        NSApp.activate(ignoringOtherApps: true)

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            var rawInput = inputField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !rawInput.isEmpty {
                if !rawInput.contains("://") {
                    rawInput = "https://" + rawInput
                }
                if let url = URL(string: rawInput) {
                    print("[Webpaper] Setting URL for display '\(controller.screenName)': \(url.absoluteString)")
                    controller.loadURL(url)
                    rebuildMenu()
                }
            }
        }
    }

    // MARK: - NSMenuDelegate

    public func menuWillOpen(_ menu: NSMenu) {
        rebuildMenu()
    }
}
