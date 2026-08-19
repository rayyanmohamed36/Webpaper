import Foundation
import AppKit

public enum WallpaperSource: Equatable {
    case localFile
    case webURL(URL)
}

public final class WallpaperManager {
    public static let shared = WallpaperManager()

    private let fileManager = FileManager.default
    private let appFolderName = "Webpaper"
    private let defaultFileName = "index.html"

    private let kDefaultSourceTypeKey = "webpaper_default_source_type"
    private let kDefaultCustomURLKey = "webpaper_default_custom_url"

    /// Directory in ~/Library/Application Support/Webpaper
    public var userWallpaperDirectoryURL: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent(appFolderName, isDirectory: true)
    }

    /// Full path to index.html in the user's Wallpaper directory
    public var userWallpaperIndexURL: URL {
        return userWallpaperDirectoryURL.appendingPathComponent(defaultFileName)
    }

    private init() {
        ensureWallpaperDirectoryExists()
    }

    // MARK: - Per-Display Source Configuration

    private func keyForDisplaySourceType(_ displayID: String) -> String {
        return "webpaper_source_type_\(displayID)"
    }

    private func keyForDisplayCustomURL(_ displayID: String) -> String {
        return "webpaper_custom_url_\(displayID)"
    }

    /// Retrieves the wallpaper source for a specific display ID (or fallback to global default)
    public func sourceForDisplay(displayID: String) -> WallpaperSource {
        let typeKey = keyForDisplaySourceType(displayID)
        let urlKey = keyForDisplayCustomURL(displayID)

        let type = UserDefaults.standard.string(forKey: typeKey) ?? UserDefaults.standard.string(forKey: kDefaultSourceTypeKey) ?? "local"
        if type == "url" {
            let urlString = UserDefaults.standard.string(forKey: urlKey) ?? UserDefaults.standard.string(forKey: kDefaultCustomURLKey)
            if let urlString = urlString, let url = URL(string: urlString) {
                return .webURL(url)
            }
        }
        return .localFile
    }

    public func customURLStringForDisplay(displayID: String) -> String? {
        let urlKey = keyForDisplayCustomURL(displayID)
        return UserDefaults.standard.string(forKey: urlKey) ?? UserDefaults.standard.string(forKey: kDefaultCustomURLKey)
    }

    public func setCustomURLForDisplay(displayID: String, url: URL) {
        UserDefaults.standard.set("url", forKey: keyForDisplaySourceType(displayID))
        UserDefaults.standard.set(url.absoluteString, forKey: keyForDisplayCustomURL(displayID))
        // Also update default fallback
        UserDefaults.standard.set("url", forKey: kDefaultSourceTypeKey)
        UserDefaults.standard.set(url.absoluteString, forKey: kDefaultCustomURLKey)
    }

    public func setLocalTemplateForDisplay(displayID: String) {
        UserDefaults.standard.set("local", forKey: keyForDisplaySourceType(displayID))
        UserDefaults.standard.set("local", forKey: kDefaultSourceTypeKey)
    }

    // MARK: - Template Seeding & File Management

    /// Ensures ~/Library/Application Support/Webpaper exists and has an index.html file
    public func ensureWallpaperDirectoryExists() {
        let dir = userWallpaperDirectoryURL
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }

        let destinationFile = userWallpaperIndexURL
        if !fileManager.fileExists(atPath: destinationFile.path) {
            seedDefaultTemplate(to: destinationFile)
        }
    }

    /// Seeds index.html from bundle resources or fallback locations
    private func seedDefaultTemplate(to destination: URL) {
        // 1. Try SPM resource bundle (Bundle.module)
        #if SWIFT_PACKAGE
        if let bundlePath = Bundle.module.url(forResource: "index", withExtension: "html", subdirectory: "Resources") ??
                            Bundle.module.url(forResource: "index", withExtension: "html") {
            if let _ = try? fileManager.copyItem(at: bundlePath, to: destination) {
                print("[Webpaper] Seeded default template from SPM Bundle.module.")
                return
            }
        }
        #endif

        // 2. Try main bundle
        if let mainBundleURL = Bundle.main.url(forResource: "index", withExtension: "html") {
            if let _ = try? fileManager.copyItem(at: mainBundleURL, to: destination) {
                print("[Webpaper] Seeded default template from main bundle.")
                return
            }
        }

        // 3. Try relative paths from executable / current working directory
        let potentialPaths = [
            Bundle.main.bundleURL.appendingPathComponent("Resources/index.html"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Resources/index.html"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Sources/Resources/index.html")
        ]

        for path in potentialPaths {
            if fileManager.fileExists(atPath: path.path) {
                if let _ = try? fileManager.copyItem(at: path, to: destination) {
                    print("[Webpaper] Seeded default template from \(path.path)")
                    return
                }
            }
        }

        // 4. Fallback inline template if no file was found
        let fallbackHTML = """
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="UTF-8">
          <style>
            body { margin: 0; background: radial-gradient(circle, #1e1b4b 0%, #030712 100%); overflow: hidden; }
            h1 { color: #818cf8; font-family: sans-serif; text-align: center; margin-top: 20%; font-size: 3rem; }
          </style>
        </head>
        <body>
          <h1>Webpaper Active</h1>
        </body>
        </html>
        """
        try? fallbackHTML.write(to: destination, atomically: true, encoding: .utf8)
        print("[Webpaper] Seeded fallback inline template.")
    }

    /// Opens the wallpaper directory in Finder
    public func openInFinder() {
        ensureWallpaperDirectoryExists()
        NSWorkspace.shared.selectFile(userWallpaperIndexURL.path, inFileViewerRootedAtPath: userWallpaperDirectoryURL.path)
    }
}
