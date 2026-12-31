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

Choose a theme in **Appearance** to style both the dock and Quick Access. The switcher keeps the theme even when the dock is off. Animated themes show a still scene above the window list.

Enable **Quick Access** and allow Dockie in **System Settings → Privacy & Security → Accessibility**. Dockie checks again when permission changes. The switcher lists individual windows, including minimized windows and multiple windows of the same app.

| Shortcut | Action |
|---|---|
| Hold Option (Alt) and press Tab | Select the next window |
| Hold Shift and Option and press Tab | Select the previous window |
| Release Option, press Return or click a row | Bring the selected window forward |
| Escape | Cancel without changing windows |

Command+Tab still opens the macOS app switcher. Quick Access does not require Screen Recording.

## Transcribe audio

1. Open **Settings → Recordings** and select the model and spoken language. **Telegram TinyASR** includes Vietnamese, English, Spanish, Italian and Portuguese. **Apple Speech** lists languages supported by the Mac. A down arrow marks languages that require a one-time download from Apple. Choose **Download** to install one.
2. Select an input, system output, or both. macOS may ask for Microphone or Screen & System Audio Recording access. Selecting another output also changes your Mac’s sound output.
3. Enable **Transcribe automatically after recording** to have Dockie record and transcribe locally. For manual transcription, turn off **Save to Voice Memos** before recording. Dockie cannot read audio saved privately by Voice Memos.
4. Use **Record Audio** or Control+Option+M to start and stop. To transcribe an existing Dockie recording, click the speech bubble beside it on the dock, or select it in **Recordings and Transcripts** and click **Transcribe**.
5. Read, select or copy the text, or open the saved text file. To try a second model or language, change the selection and click **Transcribe** again. Switching back shows the previous transcript. Canceling a job leaves the audio intact.

Recordings live in `~/Music/Dockie`. A file such as `Recording.m4a.dockie-tinyasr-en.txt` sits beside its source audio. Dockie processes one recording at a time and finishes pending jobs before quitting. Moving a recording to the Trash from Dockie also moves transcripts still tagged as created by Dockie. Externally edited or moved text files may need separate cleanup.

## Verification

Run these commands from the project root. The tests use temporary profiles, generated speech and isolated windows. No microphone input is required.

```sh
Tests/run.sh Tests/LocalizationTests.swift
Tests/run.sh Tests/IntegrationTests.swift
Tests/TinyASR.sh
Tests/AppleSpeech.sh
Tests/QuickAccess.sh
```

The integration and Quick Access tests need a logged-in graphical session. Run `Tests/QuickAccess.sh --render` to save previews of every theme in `build/quick-access/`. To exercise real window activation and restoration from a terminal with Accessibility access, use `Tests/QuickAccess.sh --windows`.

Speech tests use macOS voices. The Apple test skips recognition if no English model is installed and never initiates a download.
