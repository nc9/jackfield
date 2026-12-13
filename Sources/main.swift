// Jackfield: menu bar app that keeps ranked preference lists for mics and audio outputs.
// When devices connect/disconnect (or macOS auto-switches right after one does), the default
// becomes the highest-ranked available device. Manual switches at other times are respected.
import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    let model = Model()
    var item: NSStatusItem!
    let popover = NSPopover()
    let settings = SettingsWindow()
    var subs = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.toolTip = "Jackfield"

        let host = NSHostingController(rootView: PopoverView(m: model, openSettings: { [unowned self] in self.openSettings() }, quit: { NSApp.terminate(nil) }))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        popover.delegate = self

        Publishers.CombineLatest4(model.$current, model.$micsOff, model.$soundOff, model.$menuIcon)
            .map { cur, micsOff, soundOff, style in
                micsOff ? "mic.slash.fill" : soundOff ? "speaker.slash.fill"
                    : style == "glyph" ? "jackfield" : symbol(for: cur[.output], .output)
            }
            .removeDuplicates()
            .sink { [weak self] s in self?.setIcon(s) }
            .store(in: &subs)
        model.$enabled
            .sink { [weak self] on in self?.item.button?.appearsDisabled = !on }
            .store(in: &subs)

        // `--open-menu`: open the popover on launch (used to take the README screenshot)
        if CommandLine.arguments.contains("--open-menu") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.toggle() }
        }
        if CommandLine.arguments.contains("--open-settings") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.openSettings() }
        }
    }

    func openSettings() {
        popover.performClose(nil)
        settings.show(model)
    }

    private func setIcon(_ s: String) {
        if s == "jackfield" { item.button?.image = jackfieldGlyph(); return }
        let img = NSImage(systemSymbolName: s, accessibilityDescription: "Jackfield")
            ?? NSImage(systemSymbolName: "hifispeaker.2", accessibilityDescription: "Jackfield")
        img?.isTemplate = true
        item.button?.image = img
    }

    @objc func toggle() {
        guard let button = item.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            model.visible = true
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func popoverDidClose(_ n: Notification) { model.visible = false }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

/// Menu bar mark: two jacks joined by a hanging cable (Resources/icon.svg's menu glyph), drawn as a template image.
func jackfieldGlyph() -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
        let k: CGFloat = 18.0 / 72.0
        NSColor.black.set()
        for cx in [18.0, 54.0] {
            let ring = NSBezierPath(ovalIn: NSRect(x: (cx - 10.4) * k, y: (22 - 10.4) * k, width: 20.8 * k, height: 20.8 * k))
            ring.lineWidth = 5.6 * k
            ring.stroke()
            NSBezierPath(ovalIn: NSRect(x: (cx - 4.4) * k, y: (22 - 4.4) * k, width: 8.8 * k, height: 8.8 * k)).fill()
        }
        let cable = NSBezierPath()
        cable.move(to: NSPoint(x: 18 * k, y: 32.4 * k))
        cable.curve(to: NSPoint(x: 54 * k, y: 32.4 * k), controlPoint1: NSPoint(x: 18 * k, y: 66 * k), controlPoint2: NSPoint(x: 54 * k, y: 66 * k))
        cable.lineWidth = 7.2 * k
        cable.lineCapStyle = .round
        cable.stroke()
        return true
    }
    img.isTemplate = true
    img.accessibilityDescription = "Jackfield"
    return img
}
