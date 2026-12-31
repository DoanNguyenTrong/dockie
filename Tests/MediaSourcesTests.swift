import AppKit

/// Pure ownership checks. Never query the Mac's active output processes.
@main enum MediaSourcesTests {
    static func main() {
        typealias App = MediaSources.App
        let editor = App(id: "org.example.Editor", pid: 100, path: "/Apps/Editor.app", policy: .regular)!
        let beta = App(id: "org.example.Editor.Beta", pid: 101, path: "/Apps/Editor Beta.app", policy: .regular)!
        let browser = App(id: "com.google.Chrome", pid: 102, path: "/Apps/Chrome.app", policy: .regular)!
        let safari = App(id: "com.apple.Safari", pid: 103, path: "/Apps/Safari.app", policy: .regular)!
        let music = App(id: "com.spotify.client", pid: 104, path: nil, policy: .accessory)!
        let apps = [editor, beta, browser, safari, music]
        func owner(_ id: String?, pid: pid_t = 900, path: String? = nil) -> String? {
            MediaSources.owner(id: id, pid: pid, executable: path, running: apps)
        }

        precondition(owner(editor.id) == editor.id)
        precondition(owner(nil, pid: editor.pid) == editor.id)
        precondition(owner("org.example.Editor.Beta.helper.renderer") == beta.id)
        precondition(owner("org.example.EditorPlus.helper") == nil)
        precondition(owner("com.google.Chrome.helper") == browser.id)
        precondition(owner("com.spotify.client.helper") == music.id)
        precondition(owner("org.example.Other.helper", path: "/Apps/Editor.app/Contents/Frameworks/Audio") == editor.id)
        precondition(owner(nil, path: "/Apps/Editor.app.old/Contents/MacOS/Audio") == nil)
        precondition(owner("com.apple.WebKit.GPU", path: "/Apps/Editor.app/Contents/XPCServices/Audio") == editor.id)
        precondition(owner("com.apple.WebKit.GPU") == safari.id)
        precondition(MediaSources.owner(id: "com.apple.WebKit.GPU", pid: 900, executable: nil, running: [editor]) == nil)
        precondition(owner("com.apple.Music") == nil)
        print("Passed regular app, helper, path, accessory and WebKit attribution checks.")

        for id in ["app.dockie.mac", "app.dockie.mac.helper", "com.apple.systemsoundserver",
                   "com.apple.notificationcenterui", "com.apple.audio.coreaudiod", "com.apple.controlcenter"] {
            precondition(App(id: id, pid: 901, path: nil, policy: .regular) == nil)
            precondition(owner(id, path: "/Apps/Editor.app/Contents/Service") == nil)
        }
        precondition(App(id: "com.google.Chrome.helper", pid: 902, path: nil, policy: .accessory) == nil)
        precondition(App(id: "org.example.Daemon", pid: 903, path: nil, policy: .prohibited) == nil)
        precondition(App(id: nil, pid: 904, path: nil, policy: .regular) == nil)
        print("Passed system, daemon, unnamed process and self-exclusion checks.")

        // Safari's output process can outlive playback by more than five seconds.
        let quiet: Set<String> = ["ReloadButton", "ShareButton"]
        let audible: Set<String> = ["UnifiedField._audioIndicator", "ReloadButton"]
        precondition(SafariAudioIndicator.state(in: [quiet]) == false)
        precondition(SafariAudioIndicator.state(in: [quiet, audible]) == true)
        precondition(SafariAudioIndicator.state(in: [nil, audible]) == true)
        precondition(SafariAudioIndicator.state(in: [quiet, nil]) == nil)
        precondition(SafariAudioIndicator.state(in: [[], ["ShareButton"]]) == nil)
        precondition(SafariAudioIndicator.state(in: []) == nil)
        let mixed: Set<String> = [safari.id, editor.id]
        precondition(MediaSources.playbackSources(mixed, safari: false) == [editor.id])
        precondition(MediaSources.playbackSources(mixed, safari: nil) == mixed)
        precondition(MediaSources.playbackSources(mixed, safari: true) == mixed)
        precondition(MediaSources.playbackSources([], safari: true).isEmpty)
        print("Passed Safari toolbar detection, multiple windows, other outputs and CoreAudio fallback.")

        var history = SafariAudioIndicator.History()
        precondition(history.resolve(nil, pid: 103, now: 0) == nil)
        precondition(history.resolve(false, pid: 103, now: 1) == false)
        precondition(history.resolve(nil, pid: 103, now: 2) == false)
        precondition(history.resolve(true, pid: 103, now: 2.1) == true)
        precondition(history.resolve(nil, pid: 103, now: 2.2) == nil)
        precondition(history.resolve(false, pid: 103, now: 3) == false)
        precondition(history.resolve(nil, pid: 103, now: 6) == nil)
        precondition(history.resolve(false, pid: 103, now: 7) == false)
        precondition(history.resolve(nil, pid: 104, now: 8) == nil)
        print("Passed transient toolbar timeouts, immediate resume, prolonged unavailability and Safari relaunch.")
    }
}
