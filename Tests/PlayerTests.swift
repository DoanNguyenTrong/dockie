import Foundation

/// Synthetic tab reports and generated scripts only. No Apple events or browser access.
@main enum PlayerTests {
    static func main() {
        let watch = "https://www.youtube.com/watch?v=AbCdEfg_123"
        let home = "https://www.youtube.com/"
        let movie = "https://vimeo.com/1"
        let song = "false\t\(watch)\tSong - YouTube\n"
        let tabs = "true\t\(home)\t(9) YouTube\r\n" + song + "false\t\(movie)\tMovie on Vimeo\n"
        precondition(Player.pick(tabs, last: home)?.page.title == "Song")
        precondition(Player.pick(tabs, last: movie)?.page.title == "Movie")
        let active = song + "true\t\(movie)\tMovie on Vimeo\n"
        precondition(Player.pick(active, last: watch)?.url == movie)
        let marked = active + "false\t\(watch)\t(3) ▶️ New song - YouTube\n"
        precondition(Player.pick(marked, last: movie)?.page.title == "New song")
        let choices = Player.candidates(marked)
        precondition(choices.map { $0.url } == [watch, movie])
        precondition(choices.first?.page.title == "New song")
        precondition(Player.candidates("bad\t\(watch)\tSong\ntrue\t\(movie)\tTitle\textra\ntrue\t\(watch)\t\n").isEmpty)
        print("Passed play marker, active tab, history, deduplication and malformed row checks.")

        let music = "https://music.youtube.com/"
        precondition(Player.page(music, "Bài hát - YouTube Music")?.title == "Bài hát")
        precondition(Player.page(music, "Home - YouTube Music") == nil)
        precondition(Player.page(music, "YouTube") == nil)
        precondition(Player.page(home + "results?search_query=song", "Song - YouTube") == nil)
        precondition(Player.page(home + "feed/subscriptions", "Subscriptions - YouTube") == nil)
        precondition(Player.page(watch, "YouTube") == nil)
        precondition(Player.page(home + "shorts/AbCdEfg_123", "Clip - YouTube")?.lookup?.hasSuffix("v=AbCdEfg_123") == true)
        precondition(Player.page("https://soundcloud.com/a/b?secret_token=s-123", "Demo by Singer") == nil)
        precondition(Player.page("https://soundcloud.com/a/b/s-123", "Demo by Singer") == nil)
        precondition(Player.gecko("Song - YouTube — Firefox Riêng tư") == nil)
        print("Passed navigation, media title and private link checks.")

        let chrome = "com.google.Chrome"
        for (id, safari) in [(chrome, false), ("com.apple.Safari", true)] {
            let read = Player.tabScript(id, safari: safari)
            let focus = Player.focusTabScript(id, exactURL: watch)!
            for script in [read, focus] {
                precondition(script.contains("is running"))
                precondition(script.contains(safari ? "Private Browsing" : "mode of w"))
                precondition(!script.contains("open location") && !script.contains("make new") && !script.contains("set URL of"))
            }
            precondition(read.contains(safari ? "index of current tab of w" : "active tab index of w"))
            precondition(focus.contains("considering case") && focus.contains("URL of tab i of w is wantedURL"))
            precondition(focus.contains(safari ? "set current tab of w" : "set active tab index of w"))
            precondition(focus.contains("return true") && focus.contains("return false"))
        }
        for url in [watch + "\"", watch + "\nreturn true", watch + "\\", "https://x@youtube.com/", "file://youtube.com/", "https://youtube.com.example.org/"] {
            precondition(Player.focusTabScript(chrome, exactURL: url) == nil)
        }
        precondition(Player.focusTabScript("org.example.other", exactURL: watch) == nil)
        precondition(!Player.tabScript("org.example.other", safari: false).contains("tell application"))
        print("Passed allowlist, exact URL and existing tab focus script checks.")
    }
}
