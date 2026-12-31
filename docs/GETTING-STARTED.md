# Dockie for macOS

Dockie runs in the menu bar. Its customizable dock and Quick Access window switcher work independently. Open the menu bar icon to reach **Settings** even if you turn both off.

## Build and launch

Use an Apple silicon Mac with macOS 26 or later, Xcode 26 or its Command Line Tools, Git and a current [Rust toolchain](https://rustup.rs/) with Cargo. Run these commands from the project directory.

```sh
./build.sh
open build/Dockie.app
```

For a faster development build, run `FAST="-Onone -j8" ./build.sh`. Both build modes write to `build/Dockie.app` inside the repository.

The first build fetches the [pinned TinyASR source and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84). The build cache lives in `build/tinyasr`. The app includes the native runtime, two model packs, voice activity detection, paragraph segmentation and [third-party notices](../tools/tinyasr-notices.txt). Running TinyASR requires neither Rust nor a network connection.

To install the app at `/Applications/Dockie.app`, run `./build.sh install`. This replaces a previous Dockie installation. Quit Dock Studio before launching Dockie. On first launch Dockie copies an existing `~/Library/Application Support/Ben/config.json` to `~/Library/Application Support/Dockie/config.json` if needed. Older recordings and screenshots stay in their original folders. The app has a new bundle identifier, so macOS may ask for permissions again.

## Choose a language

Choose **English** in the welcome window or in **Cài đặt → Chung → Ngôn ngữ**. Dockie starts in Vietnamese. The choice updates the interface immediately and persists across launches. macOS controls the language of system permission dialogs. The spoken language for recognition is separate.

## Switch windows

Open **Settings → Appearance**. **Dock** starts on and **Quick Access** starts off. Turning off the dock restores the macOS Dock if Dockie was replacing it. Turning the dock back on reapplies your replacement preference.

Choose a theme in **Appearance** to style both the dock and Quick Access. The switcher keeps the theme even when the dock is off. Animated themes show a still scene above the icons.

Enable **Quick Access** and allow Dockie in **System Settings → Privacy & Security → Accessibility**. Dockie checks again when permission changes. Each window has an icon with the app name underneath. The selected window’s title appears above the row, so you can distinguish windows of the same app. Minimized windows remain available. If the icons fill the screen, keep pressing Tab to move along the row.

| Shortcut | Action |
|---|---|
| Hold Option (Alt) and press Tab | Select the next window |
| Hold Shift and Option and press Tab | Select the previous window |
| Release Option, press Return or click an icon | Bring the selected window forward |
| Escape | Cancel without changing windows |

Command+Tab still opens the macOS app switcher. Quick Access does not require Screen Recording.

## Transcribe audio

1. Open the dock’s audio recording widget. Choose **Model** and **Language** below the input and output menus. These choices also appear in **Settings → Recordings**. Each model remembers its own spoken language. **Telegram TinyASR** includes Vietnamese, English, Spanish, Italian and Portuguese. **Apple Speech** lists languages supported by the Mac. A down arrow marks languages that require a one-time download from Apple. Choose **Download** in the widget to install one.
2. Select an input, system output, or both. macOS may ask for Microphone or Screen & System Audio Recording access. Selecting another output also changes your Mac’s sound output.
3. Enable **Auto-transcribe** in the widget to have Dockie record and transcribe locally. For manual transcription, turn off **Save to Voice Memos** before recording. Dockie cannot read audio saved privately by Voice Memos.
4. Click the red record button or press Control+Option+M to start and stop. With **Auto-transcribe** on, the widget shows the transcript below the new recording. Click the speech bubble next to a recent recording to transcribe it, show its saved text or collapse it.
5. Select part of the text or click **Copy** to copy the whole transcript, including any text below the scroll area. To try a different model or language, switch it in the widget and click **Transcribe**. Switching back shows the previous transcript. Canceling a job leaves the audio intact. For older recordings or to open a saved text file, go to **Settings → Recordings → Recordings and Transcripts**.

Recordings live in `~/Music/Dockie`. A file such as `Recording.m4a.dockie-tinyasr-en.txt` sits beside its source audio. Dockie processes one recording at a time and finishes pending jobs before quitting. Moving a recording to the Trash from Dockie also moves transcripts still tagged as created by Dockie. Externally edited or moved text files may need separate cleanup.

## Verification

Run these commands from the project root. The tests use temporary profiles, generated speech and isolated windows. No microphone input is required.

```sh
Tests/run.sh Tests/LocalizationTests.swift
Tests/run.sh Tests/IntegrationTests.swift
Tests/TinyASR.sh
Tests/AppleSpeech.sh
Tests/QuickAccess.sh
Tests/run.sh Tests/VoicePanelTests.swift
```

The integration, Quick Access and recording popup tests need a logged-in graphical session. Run `Tests/QuickAccess.sh --render` to save previews of every theme in `build/quick-access/`. To exercise real window activation and restoration from a terminal with Accessibility access, use `Tests/QuickAccess.sh --windows`. Run `Tests/run.sh Tests/VoicePanelTests.swift --render` for English and Vietnamese transcript previews in `build/voice-panel/`.

Speech tests use macOS voices. The Apple test skips recognition if no English model is installed and never initiates a download.
