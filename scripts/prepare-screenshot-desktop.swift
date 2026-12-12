// Prepares a CI Mac's desktop for the README screenshots: a Retina display mode if there is
// one, and the standard macOS wallpaper. Changes the display settings of the Mac it runs on.
//
// Usage: swift scripts/prepare-screenshot-desktop.swift
import AppKit

let display = CGMainDisplayID()
let options = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
let modes = CGDisplayCopyAllDisplayModes(display, options) as? [CGDisplayMode] ?? []
let retina = modes.filter { $0.pixelWidth == 2 * $0.width && (1280...1920).contains($0.width) }
print("\(modes.count) display modes, \(retina.count) suitable Retina modes")

if let mode = retina.min(by: { $0.width < $1.width }) {
    var config: CGDisplayConfigRef?
    CGBeginDisplayConfiguration(&config)
    CGConfigureDisplayWithDisplayMode(config, display, mode, nil)
    let result = CGCompleteDisplayConfiguration(config, .forSession)
    print("Switched to \(mode.width)x\(mode.height) @2x: \(result == .success ? "ok" : "error \(result.rawValue)")")
}

let wallpapers = ["/System/Library/CoreServices/DefaultDesktop.heic", "/System/Library/CoreServices/DefaultDesktop.jpg"]
if let path = wallpapers.first(where: FileManager.default.fileExists(atPath:)) {
    for screen in NSScreen.screens {
        do {
            try NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: path), for: screen, options: [:])
            print("Set wallpaper \(path)")
        } catch {
            print("::warning::Could not set the wallpaper: \(error.localizedDescription)")
        }
    }
} else {
    print("::warning::No standard wallpaper found")
}
