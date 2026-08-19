# Webpaper 🌐✨

> **Turn any website, web app, dashboard, or WebGL experience into your live macOS desktop wallpaper.**

Webpaper is an ultra-lightweight, high-performance native macOS app that seamlessly renders live websites and web applications directly on your desktop background—with optional full mouse and keyboard interaction.

Whether you want a live GitHub dashboard, an interactive Three.js 3D world, a Notion workspace, a real-time stock/crypto ticker, or your own `localhost` dev server running behind your icons, Webpaper makes it effortless.

---

## 🌟 What You Can Do

- 📊 **Live Productivity Dashboards**: Keep your Notion pages, GitHub activity, Linear boards, Google Calendar, Daily.dev, or Grafana dashboards always visible on your desktop.
- 🎨 **3D & Generative WebGL Art**: Run stunning interactive web experiences from Three.js, ShaderToy, p5.js, Spline 3D, and Canvas animations at a silky-smooth 60/120 FPS.
- ⚡ **Local Web Development**: Point Webpaper to `http://localhost:3000` or `http://localhost:5173` to test and preview your web applications directly as a desktop wallpaper with instant hot reloading.
- 🎵 **Music & Ambient Visualizers**: Run browser-based audio visualizers, ambient soundscapes, weather radars, and clock widgets.
- 🖥️ **Multi-Monitor Superpowers**: Display completely independent websites or dashboards on each connected monitor (e.g., an aesthetic WebGL canvas on your primary screen and a live monitoring dashboard on your secondary screen).

---

## ⚡ Key Features

- **🌐 Any Web URL Support**: Load any public URL, private intranet, or local HTTP server in seconds (`⌘U`).
- **🖱️ Two Interaction Modes**:
  - **Click-Through Mode (Default)**: Normal clicks pass straight through to your desktop files, folders, and icons.
  - **Interactive Mode (`⌘I`)**: Click buttons, fill inputs, scroll pages, drag 3D objects, and navigate links right on your wallpaper.
- **🖥️ Multi-Display Independent Routing**:
  - Set a unique website URL or local template for each connected screen.
  - Dynamic hot-plugging: Automatically detects when monitors are connected, disconnected, or rearranged.
- **🔋 Zero-CPU Power Saver**:
  - Automatically freezes JavaScript animation loops and rendering when your screen locks, displays sleep, or when windows are occluded.
  - Consumes **0% CPU** during sleep and **< 30 MB RAM**—powered by native WebKit instead of heavy Electron runtimes.
- **📁 Local Custom Templates**: Includes an editable starter template at `~/Library/Application Support/Webpaper/index.html` for offline HTML/CSS/JS wallpapers.
- **🚀 Menu Bar First**: Runs cleanly as a status bar agent (`LSUIElement`) with no clutter in your Dock.

---

## 🚀 Quick Start Guide

### Setting a Website as Your Wallpaper

1. Launch Webpaper (via `swift run` or opening `Webpaper.app`).
2. Click the **✨ (Sparkles)** icon in your macOS menu bar.
3. Select **Set Web URL...** (or press `⌘U`).
4. Type or paste any website address:
   - `https://threejs.org`
   - `https://app.daily.dev`
   - `https://github.com`
   - `http://localhost:5173`
5. Press **OK**—your wallpaper will immediately transition to the live website!
6. Press **`⌘I`** whenever you want to interact with the website directly on your desktop.

---

## 🕹️ Menu Bar Controls & Shortcuts

Click the **✨** status item in your menu bar to control your desktop wallpapers:

| Menu Option | Shortcut | Description |
|---|---|---|
| **Mouse Interaction (All Displays)** | `⌘I` | Toggle between click-through mode and interactive web browsing mode. |
| **Set Web URL...** | `⌘U` | Set or change the website URL for your display. |
| **Local Template (index.html)** | `⌘L` | Switch back to your local HTML/CSS/JS wallpaper template. |
| **Pause / Resume Animations** | `⌘P` | Freeze or resume animation loops across all displays. |
| **Reload All Displays** | `⌘R` | Refresh all active webpages and local files. |
| **🖥️ Display 1, Display 2...** | Submenu | Configure independent URLs and interaction settings for each connected screen. |
| **Open Wallpaper Folder...** | `⌘O` | Open local wallpaper assets folder (`~/Library/Application Support/Webpaper`). |
| **Quit Webpaper** | `⌘Q` | Close all wallpaper windows and exit. |

---

## 🖥️ Multi-Monitor Setup

Webpaper treats every connected display as an independent canvas:

```
┌───────────────────────────┐      ┌───────────────────────────┐
│     🖥️ Display 1 (Main)    │      │   🖥️ Display 2 (Secondary) │
│                           │      │                           │
│   https://threejs.org     │      │   http://localhost:3000   │
│   (Interactive WebGL Art) │      │   (Live React Dashboard)  │
└───────────────────────────┘      └───────────────────────────┘
```

1. Connect your external monitors.
2. Click the **✨** menu bar icon.
3. Hover over the monitor you want to configure under **Displays** (e.g. `🖥️ Display 2: Studio Display`).
4. Click **Set Web URL...** to assign a dedicated website to that monitor.

---

## 🛠️ Building & Running from Source

Webpaper is built natively using **Swift Package Manager (SPM)** without requiring Xcode GUI or third-party package managers.

### 1. Run via Swift CLI

```bash
# Clone the repository
git clone https://github.com/your-username/Webpaper.git
cd Webpaper

# Run immediately in debug mode
swift run

# Build optimized release binary
swift build -c release
```

### 2. VS Code Integration

- **Build**: Press `Cmd + Shift + B`
- **Debug**: Press `F5` (using CodeLLDB)
- **Run Task**: Open `Cmd + Shift + P` → `Tasks: Run Task` → `Run Webpaper`

### 3. Create a Standalone macOS App Bundle (`Webpaper.app`)

To bundle Webpaper into a standalone `.app` that you can place in your `/Applications` folder or set as a macOS Login Item:

```bash
./scripts/bundle_app.sh
```

Launch the bundled application:
```bash
open build/Webpaper.app
```

---

## 🎨 Creating Custom Offline Wallpapers

If you prefer building offline HTML/CSS/WebGL wallpapers:

1. Click **Open Wallpaper Folder...** (`⌘O`) from the menu bar.
2. Edit `index.html` or add your own CSS, JS, Three.js shaders, or video files.
3. Click **Reload All Displays** (`⌘R`) to see your updates instantly.

### Optional Pause/Resume Lifecycle API

Webpaper broadcasts pause/resume signals so your custom wallpapers can stop animation loops when screens lock:

```javascript
// Native bridge functions
window.__webpaper_pause = function() {
    cancelAnimationFrame(animationId);
};

window.__webpaper_resume = function() {
    animationId = requestAnimationFrame(render);
};

// Or via DOM CustomEvents
window.addEventListener('webpaper-pause', () => cancelAnimationFrame(animationId));
window.addEventListener('webpaper-resume', () => render());
```

---

## ⚙️ System Requirements

- **Operating System**: macOS 13.0 (Ventura) or later (Apple Silicon & Intel supported).
- **Tooling**: Swift 5.9+ / Xcode Command Line Tools.

---

## 📄 License

MIT License. Feel free to customize and build your dream desktop!
