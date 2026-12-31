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
    }
}
