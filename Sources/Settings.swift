// Settings window (⌘,): device priority, names, auto-select; general options; privacy.
import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var m: Model
    // `--open-settings general|privacy` picks the starting tab (used for README screenshots)
    @State private var tab: String = {
        let a = CommandLine.arguments
        guard let i = a.firstIndex(of: "--open-settings"), i + 1 < a.count else { return "devices" }
        return a[i + 1]
    }()

    var body: some View {
        TabView(selection: $tab) {
            DevicesTab(m: m)
                .tabItem { Label("Devices", systemImage: "list.number") }.tag("devices")
            GeneralTab(m: m)
                .tabItem { Label("General", systemImage: "gearshape") }.tag("general")
            PrivacyTab(m: m)
                .tabItem { Label("Privacy", systemImage: "hand.raised") }.tag("privacy")
        }
        .frame(width: 560, height: 480)
    }
}

// MARK: devices

struct DevicesTab: View {
    @ObservedObject var m: Model
    @State private var kind: Kind = .output
    @State private var selected: String?

    var body: some View {
        let rows = m.rows[kind] ?? []
        let sel = rows.firstIndex { $0.uid == selected }
        VStack(alignment: .leading, spacing: 10) {
            Picker("Kind", selection: $kind) {
                ForEach(Kind.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: kind) { _ in selected = nil }

            Text("The highest connected device that is not set to never auto-select becomes the default when something connects or disconnects. Drag to reorder.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            List(selection: $selected) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { i, row in
                    PriorityRow(m: m, kind: kind, row: row, index: i).tag(row.uid)
                }
                .onMove { m.move(kind, from: $0, to: $1) }
            }
            .listStyle(.inset(alternatesRowBackgrounds: true))
            .environment(\.defaultMinListRowHeight, 30)

            HStack(spacing: 8) {
                ControlGroup {
                    Button { move(-1) } label: { Image(systemName: "chevron.up") }
                        .help("Move up")
                        .disabled(sel == nil || sel == 0)
                    Button { move(1) } label: { Image(systemName: "chevron.down") }
                        .help("Move down")
                        .disabled(sel == nil || sel == rows.count - 1)
                }
                .frame(width: 64)
                Button("Move to top") { move(.min) }
                    .disabled(sel == nil || sel == 0)
                Spacer()
                if let i = sel {
                    let row = rows[i]
                    Button("Use now") { m.use(kind, row.uid) }
                        .disabled(row.dev == nil || row.isCurrent)
                    Button("Forget") { m.forget(kind, row.uid); selected = nil }
                        .disabled(row.dev != nil)
                        .help(row.dev != nil ? "Disconnect the device to forget it" : "Remove from the list until it connects again")
                }
            }
            .controlSize(.regular)

            if let i = sel { DeviceDetail(m: m, kind: kind, row: rows[i]) }
        }
        .padding(16)
    }

    private func move(_ by: Int) {
        guard let uid = selected else { return }
        m.move(kind, uid, by: by)
    }
}

struct PriorityRow: View {
    @ObservedObject var m: Model
    let kind: Kind
    let row: Row
    let index: Int

    var body: some View {
        let live = row.dev != nil
        HStack(spacing: 10) {
            Text("\(index + 1)")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.tertiary)
                .frame(width: 18, alignment: .trailing)
            Image(systemName: symbol(for: row.dev, kind))
                .frame(width: 20)
                .foregroundStyle(row.isCurrent ? Color.accentColor : Color.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name).fontWeight(row.isCurrent ? .semibold : .regular).lineLimit(1)
                if row.name != row.deviceName {
                    Text(row.deviceName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if row.blocked {
                Text("Never auto").font(.caption).foregroundStyle(.secondary)
            }
            Text(row.isCurrent ? "In use" : live ? "Connected" : "Not connected")
                .font(.caption)
                .foregroundStyle(row.isCurrent ? Color.accentColor : live ? Color.secondary : Color(nsColor: .tertiaryLabelColor))
                .frame(width: 84, alignment: .trailing)
        }
        .opacity(live ? 1 : 0.6)
        .accessibilityElement(children: .combine)
    }
}

/// Rename and never-auto-select for the selected device.
struct DeviceDetail: View {
    @ObservedObject var m: Model
    let kind: Kind
    let row: Row
    @State private var name = ""

    var body: some View {
        HStack(spacing: 12) {
            TextField("Name", text: $name, prompt: Text(row.deviceName))
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 240)
                .onSubmit { m.rename(row.uid, name) }
                .help("Your name for this device. Leave empty to use the name it reports.")
            Button("Rename") { m.rename(row.uid, name) }
                .disabled(name == (row.name == row.deviceName ? "" : row.name))
            Spacer()
            Toggle("Never auto-select", isOn: Binding(get: { row.blocked }, set: { _ in m.toggleBlock(kind, row.uid) }))
                .help("Never pick this device automatically. You can still choose it by hand.")
        }
        .onAppear { load() }
        .onChange(of: row.uid) { _ in load() }
    }

    private func load() { name = row.name == row.deviceName ? "" : row.name }
}

// MARK: general

struct GeneralTab: View {
    @ObservedObject var m: Model
    @State private var atLogin = LoginItem.isEnabled

    var body: some View {
        Form {
            Toggle("Open at login", isOn: $atLogin)
                .onChange(of: atLogin) { LoginItem.set($0) }
            Toggle("Auto-switch by priority", isOn: $m.enabled)
            Text("When off, Jackfield only shows and switches devices when you click them.")
                .font(.caption).foregroundStyle(.secondary)
            Picker("Menu bar icon", selection: $m.menuIcon) {
                Text("Jackfield").tag("glyph")
                Text("Current output").tag("output")
            }
            .pickerStyle(.radioGroup)
            LabeledContent("macOS sound") {
                Button("Open Sound settings") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Sound-Settings.extension")!)
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: privacy

struct PrivacyTab: View {
    @ObservedObject var m: Model

    var body: some View {
        Form {
            Section {
                Toggle("Mics off", isOn: $m.micsOff)
                Text("Mutes every microphone, including ones that connect later. Devices without a mute switch have their gain set to zero.")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("Sound off", isOn: $m.soundOff)
                Text("Mutes every audio output the same way.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Text("Turning a switch off restores only what Jackfield changed, even after a restart. Cameras have no off switch in macOS: cover the lens or unplug it.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(Kind.audio) { k in
                if let names = m.unprotected[k], !names.isEmpty {
                    Section("Still live (\(k.title.lowercased()))") {
                        ForEach(names, id: \.self) { Text($0).foregroundStyle(.red) }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: window

final class SettingsWindow {
    private var window: NSWindow?

    func show(_ m: Model) {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(m: m)))
            w.title = "Jackfield settings"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
