import AppKit
import AVFoundation
import SwiftUI

/// Run with Tests/run.sh Tests/VoicePanelTests.swift [--render] in a logged-in macOS session.
@main @MainActor enum VoicePanelTests {
    static func main() throws {
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else { fatalError("Use Tests/run.sh") }
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApp.appearance = NSAppearance(named: .darkAqua)
        let store = Store.shared
        store.config.language = .en
        store.config.theme = .dienbien
        store.config.autoTranscribe = true
        store.config.tinyASRModel = .en
        let queue = Transcripts.shared

        // Saved sidecars let the popup run without microphone, speech recognition or personal files.
        let brief = "Please send the revised design on Friday.\nWe’ll review it together at 10 am."
        let vietnamese = "Hãy gửi bản thiết kế mới vào thứ Sáu."
        let apple = "Send the revised design on Friday. We'll review it at ten."
        let long = String(repeating: "Hãy gửi bản thiết kế mới vào thứ Sáu. Chúng ta sẽ cùng xem lại lúc 10 giờ.\n", count: 12)
        func recording(_ text: String, _ language: TinyASRModel) throws -> URL {
            let url = try Media.new("Recording", "m4a", Media.voices)
            try Data().write(to: url)
            try TranscriptRequest(audio: url, model: .tinyASR(language)).save(text)
            return url
        }
        let older = try recording(long, .vi)
        _ = try recording("Another recording.", .en)
        let latest = try recording(brief, .en)
        try TranscriptRequest(audio: latest, model: .tinyASR(.vi)).save(vietnamese)
        try TranscriptRequest(audio: latest, model: .apple("en-US")).save(apple)
        queue.selected = latest

        let panel = KeyPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.appearance = NSApp.appearance
        panel.isOpaque = false
        panel.backgroundColor = .clear
        let host = FirstClickView(rootView: PopFrame(kind: .widget(.voice), theme: store.theme) { [weak panel] size in
            panel?.setContentSize(size)
        })
        host.sizingOptions = []
        panel.contentView = host
        let leftEdge = NSScreen.screens.map { $0.frame.minX }.min() ?? 0
        panel.setFrame(CGRect(origin: CGPoint(x: leftEdge - 1000, y: 0), size: host.fittingSize), display: true)
        panel.orderBack(nil)
        defer { panel.orderOut(nil) }

        // Inspect the selectable text fields inside this test's own SwiftUI host.
        func selectableText(_ view: NSView) -> [String] {
            if let field = view as? NSTextField, field.isSelectable { return [field.stringValue] }
            return view.subviews.flatMap(selectableText)
        }
        func expect(_ text: String?, _ name: String) throws {
            let expected = text.map { [$0] } ?? []
            for _ in 0..<40 {
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                if selectableText(host) == expected { break }
            }
            // Avoid including the user's device name in synthetic screenshots.
            AudioIO.shared.defaultInput = "Built-in Microphone"
            RunLoop.main.run(until: Date().addingTimeInterval(0.3))
            host.layoutSubtreeIfNeeded()
            precondition(selectableText(host) == expected, "Unexpected selectable transcript in \(name): \(selectableText(host))")
            precondition(!queue.isBusy && queue.waiting.isEmpty && queue.failures.isEmpty,
                         "Changing a speech preference must not start recognition")
            if CommandLine.arguments.contains("--render") {
                let dir = URL(fileURLWithPath: "build/voice-panel", isDirectory: true)
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let image = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
                host.cacheDisplay(in: host.bounds, to: image)
                try image.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(name + ".png"))
            }
        }

        try expect(brief, "en")
        let shortSize = host.bounds.size
        // Change the spoken language and engine in the same open popup, keeping its UI in English.
        store.config.tinyASRModel = .vi
        try expect(vietnamese, "tinyasr-vi")
        store.config.appleSpeechLanguage = "en-US"
        store.config.speechEngine = .apple
        try expect(apple, "apple")
        store.config.speechEngine = .tinyASR
        try expect(vietnamese, "tinyasr-restored")
        store.config.tinyASRModel = .es
        try expect(nil, "no-transcript")
        precondition(queue.selected == latest && store.config.language == .en)

        store.config.tinyASRModel = .vi
        store.config.language = .vi
        queue.selected = older
        try expect(long, "vi")
        precondition(host.bounds.width == shortSize.width && host.bounds.height <= shortSize.height + 120)
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        precondition(TranscriptDetail.copy(selectableText(host)[0], to: pasteboard))
        precondition(pasteboard.string(forType: .string) == long, "Copy must include text below the scroll area")
        queue.selected = nil
        try expect(nil, "collapsed")
        precondition(host.bounds.height < shortSize.height)
        print("Passed live model and spoken-language changes, inline transcripts, full-text copy and collapse.")

        store.config.language = .en
        store.config.tinyASRModel = .en
        queue.selected = latest
        try expect(brief, "before-live")
        let samples = try speech(in: URL(fileURLWithPath: home))
        let voice = Voice.shared
        let levels = voice.levels
        let step = samples.count / levels.count
        let waveform = levels.indices.map { i in
            Double(samples[(i * step)..<((i + 1) * step)].map(abs).max() ?? 0)
        }

        // The recording is still open. Only its current words should be selectable.
        func waitForWord(_ word: String, in live: LiveTranscript) {
            for _ in 0..<200 {
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                precondition(live.failure == nil, "Live speech failed: \(String(describing: live.failure))")
                let text = live.text
                if text.localizedCaseInsensitiveContains(word), selectableText(host) == [text] {
                    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
                    if live.text == text { return }
                }
            }
            preconditionFailure("Missing live word \(word) in \(selectableText(host))")
        }

        do {
            let (input, audio) = AsyncStream<[Float]>.makeStream()
            let live = LiveTranscript(model: store.config.speechModel, input: input)
            voice.live = live
            voice.since = Date().addingTimeInterval(-2)
            defer {
                live.stop()
                audio.finish()
                voice.live = nil
                voice.since = nil
                voice.levels = levels
            }

            let split = 2 * 16_000
            audio.yield(Array(samples.prefix(split)))
            waitForWord("weather", in: live)
            let first = live.text
            audio.yield(Array(samples.dropFirst(split)))
            audio.yield(Array(repeating: 0, count: 16_000))
            voice.levels = waveform
            waitForWord("park", in: live)
            precondition(voice.on && live.text != first && live.text.localizedCaseInsensitiveContains("weather"))
            try expect(live.text, "live")
            precondition(TranscriptDetail.copy(selectableText(host)[0], to: pasteboard))
            precondition(pasteboard.string(forType: .string) == live.text)
        }
        try expect(brief, "after-live")
        print("Passed live recording text updates, full-text copy before stream finish and history restoration.")

        // Keep an existing Auto result selected to verify that clearing a temporary
        // transcript restores the same history row without starting a new job.
        let auto = TranscriptRequest(audio: latest, model: .automatic(.tinyASR))
        try auto.save(brief, detectedModel: .tinyASR(.en))
        store.config.speechModel = auto.model
        try expect(brief, "auto")
        let history = Set(voice.files)
        let saved = try Set(FileManager.default.contentsOfDirectory(atPath: Media.voices.path))
        for discard in [true, false] {
            store.config.saveRecordingAudio = discard
            let url = store.config.textOnly ? nil : try Media.new("Recording", "m4a", Media.voices)
            let input = LiveAudio(mic: true, system: false)
            let recorder = try SoundRecorder(testURL: url, mic: true, system: false, live: input)
            let preview = LiveTranscript(model: store.config.speechModel, input: input.samples)
            voice.recordingBegan(recorder, url: url, transcript: preview)
            precondition(voice.on && voice.canDiscardAudio == discard && recorder.testOutput == url)

            // Feed the real recorder and mixer, without asking for an input device.
            for i in stride(from: 0, to: samples.count, by: 3200) {
                recorder.testAppend(try packet(samples[i..<min(i + 3200, samples.count)]), system: false)
                RunLoop.main.run(until: Date().addingTimeInterval(0.025))
            }
            if discard {
                waitForWord("weather", in: preview)
                voice.levels = waveform
                try expect(preview.text, "discard-recording")
                voice.stop(discardAudio: true)
            } else {
                // Stop without waiting for detection. The final words must still be flushed.
                voice.stop()
            }
            for _ in 0..<400 {
                if !voice.starting && voice.textResult != nil { break }
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            }
            precondition(!voice.starting && !voice.on && voice.live == nil && voice.textResult === preview)
            precondition(preview.detectedModel == .tinyASR(.en) && preview.failure == nil)
            let text = preview.text
            precondition(text.localizedStandardContains("weather") && text.localizedStandardContains("park"),
                         "Incomplete transcript: \(text)")
            let remaining = try Set(FileManager.default.contentsOfDirectory(atPath: Media.voices.path))
            precondition(recorder.savedURL == nil && remaining == saved, "Audio or transcript file left behind")
            precondition(Set(voice.files) == history && queue.selected == latest && queue.drafts.isEmpty)

            panel.orderOut(nil)
            panel.orderBack(nil)
            try expect(text, discard ? "discarded" : "text-only")
            precondition(TranscriptDetail.copy(selectableText(host)[0], to: pasteboard))
            precondition(pasteboard.string(forType: .string) == text)
            voice.textResult = nil
            try expect(brief, "restored-history")
        }
        print("Passed automatic language detection, audio discard, text-only copy and history restoration.")
    }

    private static func packet(_ samples: ArraySlice<Float>) throws -> CMSampleBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
        let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        pcm.frameLength = pcm.frameCapacity
        samples.withUnsafeBufferPointer {
            pcm.floatChannelData![0].update(from: $0.baseAddress!, count: $0.count)
        }
        let timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 16_000),
                                        presentationTimeStamp: CMTime(value: Int64(samples.startIndex), timescale: 16_000),
                                        decodeTimeStamp: .invalid)
        let sample = try CMSampleBuffer(dataBuffer: nil, formatDescription: format.formatDescription,
                                        numSamples: samples.count, sampleTimings: [timing], sampleSizes: [])
        try sample.setDataBuffer(fromAudioBufferList: pcm.audioBufferList)
        try sample.setDataReadiness(.ready)
        return sample
    }

    private static func speech(in folder: URL) throws -> [Float] {
        let url = folder.appendingPathComponent("simulated-recording.caf")
        let say = Process()
        say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        say.arguments = ["-v", "Samantha", "-o", url.path, "--data-format=LEI16@16000",
                         "The weather is beautiful today and we are going to the park."]
        try say.run()
        say.waitUntilExit()
        precondition(say.terminationStatus == 0)
        let file = try AVAudioFile(forReading: url)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buffer)
        precondition(buffer.format.sampleRate == 16_000 && buffer.format.channelCount == 1)
        return Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    }
}
