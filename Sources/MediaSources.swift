import AppKit
import CoreAudio
import Darwin
import os

/// CoreAudio reports output activity, not playback metadata or audio samples.
enum MediaSources {
    private static let mediaAccessories: Set<String> = [
        "com.spotify.client", "com.apple.Music", "com.apple.TV", "com.apple.podcasts",
        "com.apple.QuickTimePlayerX", "org.videolan.vlc", "com.colliderli.iina", "com.tidal.desktop"
    ]

    private static func excluded(_ id: String) -> Bool {
        let id = id.lowercased()
        if id == "app.dockie.mac" || id.hasPrefix("app.dockie.mac.") { return true }
        switch id {
        case "com.apple.dock", "com.apple.systemuiserver", "com.apple.controlcenter",
             "com.apple.usernotificationcenter", "com.apple.notificationcenterui",
             "com.apple.systemsounds", "com.apple.systemsoundserver", "com.apple.audio.systemsoundserver",
             "com.apple.coreaudiod", "com.apple.audio.coreaudiod": return true
        default: return false
        }
    }

    struct App {
        let id: String
        let pid: pid_t
        let path: String?

        init?(id: String?, pid: pid_t, path: String?, policy: NSApplication.ActivationPolicy) {
            guard let id, !id.isEmpty, pid > 0, !excluded(id), id != "com.apple.WebKit.GPU",
                  policy == .regular || (policy == .accessory && mediaAccessories.contains(id)) else { return nil }
            self.id = id
            self.pid = pid
            self.path = path
        }
    }

    /// A helper can have an unrelated identifier. Prefer its actual host bundle
    /// over a shared identifier prefix, and use Safari only as a WebKit fallback.
    static func owner(id: String?, pid: pid_t, executable: @autoclosure () -> String?, running: [App]) -> String? {
        if let id, excluded(id) { return nil }
        if let direct = running.first(where: { $0.pid == pid }) { return direct.id }
        if let executable = executable() {
            let hosts = running.filter { app in
                guard let path = app.path, !path.isEmpty else { return false }
                return executable.hasPrefix(path + "/")
            }
            if let host = hosts.max(by: { ($0.path?.count ?? 0) < ($1.path?.count ?? 0) }) { return host.id }
        }
        guard let id, !id.isEmpty else { return nil }
        let matches = running.filter { id == $0.id || id.hasPrefix($0.id + ".") }
        if let host = matches.max(by: { $0.id.count < $1.id.count }) { return host.id }
        if id == "com.apple.WebKit.GPU" { return running.first { $0.id == "com.apple.Safari" }?.id }
        return nil
    }

    private static let safariStatus = OSAllocatedUnfairLock(initialState: SafariAudioIndicator.History())

    static func active() -> Set<String> {
        let output = processes().filter { object in
            var active: UInt32 = 0
            return read(object, kAudioProcessPropertyIsRunningOutput, into: &active) && active != 0
        }
        guard !output.isEmpty else { return [] }
        let running = NSWorkspace.shared.runningApplications.compactMap { app -> App? in
            guard !app.isTerminated else { return nil }
            return App(id: app.bundleIdentifier, pid: app.processIdentifier,
                       path: app.bundleURL?.path, policy: app.activationPolicy)
        }
        let sources = Set(output.compactMap { object -> String? in
            var pid: pid_t = 0
            guard read(object, kAudioProcessPropertyPID, into: &pid), pid > 0, pid != getpid() else { return nil }
            var raw: Unmanaged<CFString>?
            let id = read(object, kAudioProcessPropertyBundleID, into: &raw) ? raw?.takeRetainedValue() as String? : nil
            return owner(id: id, pid: pid, executable: executablePath(pid), running: running)
        })
        guard sources.contains("com.apple.Safari"), let safari = running.first(where: { $0.id == "com.apple.Safari" }) else {
            return sources
        }
        let indicator = SafariAudioIndicator.read(pid: safari.pid)
        let playing = safariStatus.withLock {
            $0.resolve(indicator, pid: safari.pid, now: ProcessInfo.processInfo.systemUptime)
        }
        return playbackSources(sources, safari: playing)
    }

    static func playbackSources(_ outputs: Set<String>, safari: Bool?) -> Set<String> {
        // WebKit can leave its CoreAudio stream running indefinitely after pause.
        // Only override that signal when Safari exposes a recognizable toolbar.
        safari == false ? outputs.subtracting(["com.apple.Safari"]) : outputs
    }

    /// Helpers without a Launch Services entry still have an executable path.
    private static func executablePath(_ pid: pid_t) -> String? {
        var path = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let size = UInt32(path.count)
        guard proc_pidpath(pid, &path, size) > 0 else { return nil }
        return String(cString: path)
    }

    private static func processes() -> [AudioObjectID] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var property = address(kAudioHardwarePropertyProcessObjectList), size: UInt32 = 0
        let stride = MemoryLayout<AudioObjectID>.stride
        guard AudioObjectGetPropertyDataSize(system, &property, 0, nil, &size) == noErr,
              size > 0, Int(size).isMultiple(of: stride) else { return [] }
        var objects = [AudioObjectID](repeating: 0, count: Int(size) / stride)
        guard AudioObjectGetPropertyData(system, &property, 0, nil, &size, &objects) == noErr else { return [] }
        return Array(objects.prefix(Int(size) / stride))
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func read<T>(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector, into value: inout T) -> Bool {
        var property = address(selector), size = UInt32(MemoryLayout<T>.size)
        return withUnsafeMutableBytes(of: &value) { bytes in
            guard let pointer = bytes.baseAddress else { return false }
            return AudioObjectGetPropertyData(object, &property, 0, nil, &size, pointer) == noErr && Int(size) == bytes.count
        }
    }
}

/// Read Safari's audio button, including when it represents a background tab.
/// Only descend into toolbar groups. Never request text, URLs or web content.
enum SafariAudioIndicator {
    // An occasional AX timeout must not turn a confirmed pause into a resume.
    // An explicit signal always wins. Fall back to CoreAudio after two missed polls.
    struct History {
        private var paused: (pid: pid_t, time: TimeInterval)?

        mutating func resolve(_ indicator: Bool?, pid: pid_t, now: TimeInterval) -> Bool? {
            if indicator == nil, let paused, paused.pid == pid, now - paused.time < 2.5 { return false }
            paused = indicator == false ? (pid, now) : nil
            return indicator
        }
    }

    static func state(in toolbars: [Set<String>?]) -> Bool? {
        if toolbars.contains(where: { $0?.contains("UnifiedField._audioIndicator") == true }) { return true }
        guard !toolbars.isEmpty, toolbars.allSatisfy({ $0?.contains("ReloadButton") == true }) else { return nil }
        return false
    }

    static func read(pid: pid_t) -> Bool? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.08)
        let deadline = ProcessInfo.processInfo.systemUptime + 0.15
        guard let windows: [AXUIElement] = Apps.ax(app, kAXWindowsAttribute) else { return nil }
        let fields = [kAXRoleAttribute, kAXIdentifierAttribute] as CFArray
        func controls(_ toolbar: AXUIElement) -> Set<String>? {
            var ids = Set<String>()
            var groups = [toolbar]
            var remaining = 100
            while let group = groups.popLast() {
                guard ProcessInfo.processInfo.systemUptime < deadline,
                      let children: [AXUIElement] = Apps.ax(group, kAXChildrenAttribute) else { return nil }
                for item in children {
                    remaining -= 1
                    var values: CFArray?
                    guard remaining >= 0, ProcessInfo.processInfo.systemUptime < deadline,
                          AXUIElementCopyMultipleAttributeValues(item, fields, [], &values) == .success,
                          let attributes = values as? [Any], attributes.count == 2 else { return nil }
                    if attributes[0] as? String == kAXGroupRole { groups.append(item) }
                    if let id = attributes[1] as? String {
                        ids.insert(id)
                        if id == "UnifiedField._audioIndicator" { return ids }
                    }
                }
            }
            return ids
        }
        var bars: [Set<String>?] = []
        for window in windows {
            guard ProcessInfo.processInfo.systemUptime < deadline else { return nil }
            guard let role: String = Apps.ax(window, kAXSubroleAttribute), role == kAXStandardWindowSubrole else { continue }
            guard let children: [AXUIElement] = Apps.ax(window, kAXChildrenAttribute),
                  let toolbar = children.first(where: { Apps.ax($0, kAXRoleAttribute) as String? == kAXToolbarRole })
            else { bars.append(nil); continue }
            let ids = controls(toolbar)
            if ids?.contains("UnifiedField._audioIndicator") == true { return true }
            bars.append(ids)
        }
        return state(in: bars)
    }
}
