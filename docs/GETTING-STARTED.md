# Dockie for macOS

Dockie lets you use the same live theme for the dock and the macOS app switcher. You can always open **Settings** from the Dockie menu bar icon, even when both features are off.

## Build and launch

Use an Apple silicon Mac with macOS 26 or later, Xcode 26 or its Command Line Tools, Git and a current [Rust toolchain](https://rustup.rs/) with Cargo. Run these commands from the project directory.

```sh
./build.sh
open build/Dockie.app
```

For a faster development build, run `FAST="-Onone -j8" ./build.sh`. Both build modes write to `build/Dockie.app` inside the repository.

The first build fetches the [pinned TinyASR source and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84). The build cache lives in `build/tinyasr`. The app includes the native runtime, two speech model packs, TinyLID language identification, voice activity detection, paragraph segmentation and [third-party notices](../tools/tinyasr-notices.txt). Running TinyASR requires neither Rust nor a network connection.

To install the app at `/Applications/Dockie.app`, run `./build.sh install`. This replaces a previous Dockie installation. Quit Dock Studio before launching Dockie. On first launch Dockie copies an existing `~/Library/Application Support/Ben/config.json` to `~/Library/Application Support/Dockie/config.json` if needed. Older recordings and screenshots stay in their original folders. The app has a new bundle identifier, so macOS may ask for permissions again.

## Choose a language

Choose **English** in the welcome window or in **Cài đặt → Chung → Ngôn ngữ**. Dockie starts in Vietnamese. The choice updates the interface immediately and persists across launches. macOS controls the language of system permission dialogs. The spoken language for recognition is separate.

## Customize the dock and app switcher

In **Settings → Appearance**, choose a theme and turn either feature on or off independently.

- **Dock** starts on. If Dockie was replacing the macOS Dock, turning this off restores it. Turning it back on reapplies your replacement preference.
- **App Switcher** starts off. Turn it on to apply your theme to the full Command+Tab panel, even when the dock is off.

Enable Dockie in **System Settings → Privacy & Security → Accessibility** so it can read the app names, button positions and current selection. The switcher needs no Screen Recording access. If you leave Accessibility off or Dockie can’t match the apps in the switcher, the standard macOS panel stays visible.

Hold Command and press Tab to switch apps as usual. macOS keeps control of app order, keyboard shortcuts and clicks. Dockie shows a single row of app icons with notification badges. Only the selected app’s name appears below the row. The selected icon grows if **Magnify on hover** is on. Animated themes follow the macOS **Reduce Motion** setting.

Dockie appears in Command+Tab while its Settings or Welcome window is open, even if **App Switcher** is off. When both windows are closed, Dockie leaves the switcher and stays available in the menu bar.

## Transcribe audio

1. Open the dock’s audio recording widget. Choose **Model** and **Language** below the input and output menus. These choices also appear in **Settings → Recordings**. Each model remembers its own spoken language. **Telegram TinyASR** includes Vietnamese, English, Spanish, Italian and Portuguese. **Apple Speech** lists languages supported by the Mac. A down arrow marks languages that require a one-time download from Apple. Choose **Download** in the widget to install one.
2. For automatic identification, select **Language → Auto-detect**. Dockie uses the first few seconds of clear speech to select one language for the whole recording. It replays the opening words to the recognizer. Detection runs on this Mac. Apple Speech needs a compatible installed language. Use TinyASR for Vietnamese and English without any extra downloads. If the clip is short or contains multiple languages, a manual selection can work better.
3. Select an input, system output, or both. macOS may ask for Microphone or Screen & System Audio Recording access. Selecting another output also changes your Mac’s sound output.
4. Enable **Auto-transcribe** in the widget to have Dockie record and transcribe locally. For manual transcription, turn off **Save to Voice Memos** before recording. Dockie cannot read audio saved privately by Voice Memos.
5. Click the red record button or press Control+Option+M. With **Auto-transcribe** on, live text appears in the widget and **Settings → Recordings** in the language you chose. You can copy it while you speak. Words may change as the model hears more audio. You can close and reopen the widget without losing the live text.
6. When **Save audio** is on, stop recording with the same control. Dockie shows a copyable draft while it processes the complete file and saves the final transcript. Click the speech bubble next to a recent recording to transcribe it, show its saved text or collapse it.
7. Select part of the text or click **Copy** to copy the whole transcript, including any text below the scroll area. To try a different model or language, switch it in the widget and click **Transcribe**. Switching back shows the previous transcript. Canceling a job leaves the audio intact. For older recordings or to open a saved text file, go to **Settings → Recordings → Recordings and Transcripts**.

### Keep just the text

- **Before starting**, enable **Auto-transcribe** and switch **Save audio** off. Dockie processes the audio in memory. Stop as usual to finish the transcript.
- **During a Dockie recording**, click **Discard audio** to stop and remove the in-progress audio file. With transcription enabled, Dockie finishes the text and keeps it available to copy. With transcription off, this discards the recording entirely. Voice Memos manages its own recordings.
- **Copy** the result before clearing it, starting another session or quitting Dockie. Closing the widget keeps the result available. Neither text-only path saves a transcript file.

### Saved recordings

Recordings live in `~/Music/Dockie`. A file such as `Recording.m4a.dockie-tinyasr-en.txt` sits beside its source audio. Dockie processes one recording at a time and finishes pending jobs before quitting. Moving a recording to the Trash from Dockie also moves transcripts still tagged as created by Dockie. Externally edited or moved text files may need separate cleanup.

## Verification

Run these commands from the project root. The tests use temporary profiles, generated speech and isolated windows. No microphone input is required.

```sh
Tests/run.sh Tests/LocalizationTests.swift
Tests/run.sh Tests/IntegrationTests.swift
Tests/TinyASR.sh
Tests/AppleSpeech.sh
Tests/run.sh Tests/SpokenLanguageDetectorTests.swift
Tests/run.sh Tests/AutoLanguageTests.swift
Tests/run.sh Tests/DiscardAudioTests.swift
Tests/run.sh Tests/LiveAudioTests.swift
Tests/run.sh Tests/LiveTinyASRTests.swift
Tests/run.sh Tests/LiveAppleSpeechTests.swift
Tests/QuickAccess.sh
Tests/run.sh Tests/VoicePanelTests.swift
```

Run the UI checks in a logged-in graphical session. Use `Tests/run.sh Tests/IntegrationTests.swift --windows` to check that opening and closing Dockie windows updates the app’s visibility in Command+Tab. Use `Tests/QuickAccess.sh --render` to render sample app rows for each theme in `build/app-switcher/`. To verify window stacking, hold Command+Tab on the running app and check that only one name appears below the selected icon. The isolated previews omit the underlying system panel. Run `Tests/run.sh Tests/VoicePanelTests.swift --render` for English and Vietnamese transcript previews in `build/voice-panel/`.

Speech tests use macOS voices. The Apple test skips recognition if no English model is installed and never initiates a download.
