import Foundation
import AppKit

// Initialize shared NSApplication
let app = NSApplication.shared

// Run as an accessory app (no Dock icon, status bar agent)
app.setActivationPolicy(.accessory)

// Attach delegate and start event loop
let delegate = AppDelegate()
app.delegate = delegate

_ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
