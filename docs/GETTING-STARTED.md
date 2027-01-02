# Dockie for macOS

Choose a live theme for the dock and another for the macOS app switcher, or use the same one for both. You can always open **Settings** from the Dockie menu bar icon, even when both features are off.

## Build and launch

Use an Apple silicon Mac with macOS 26 or later, Xcode 26 or its Command Line Tools, Git and a current [Rust toolchain](https://rustup.rs/) with Cargo. Run these commands from the project directory.

```sh
./build.sh
open build/Dockie.app
```

For a faster development build, run `FAST="-Onone -j8" ./build.sh`. Both build modes write to `build/Dockie.app` inside the repository.

The first build fetches the [pinned TinyASR source and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84). The build cache lives in `build/tinyasr`. The app includes the native runtime, two speech model packs, TinyLID language identification, voice activity detection, paragraph segmentation and [third-party notices](../tools/tinyasr-notices.txt). Running TinyASR requires neither Rust nor a network connection.

To install the app at `/Applications/Dockie.app`, run `./build.sh install`. This replaces a previous Dockie installation. Quit Dock Studio before launching Dockie. On first launch Dockie copies an existing `~/Library/Application Support/Ben/config.json` to `~/Library/Application Support/Dockie/config.json` if needed. Older recordings and screenshots stay in their original folders. The app has a new bundle identifier, so macOS may ask for permissions again.

## General settings

Choose **English** in the welcome window or in **Cài đặt → Chung → Ngôn ngữ**. Dockie starts in Vietnamese. The choice updates the interface immediately and persists across launches. macOS controls the language of system permission dialogs. The spoken language for recognition is separate.

**General** is first in the Settings sidebar. It also controls opening at login, replacing the macOS Dock, dock visibility, window spacing and updates.

**Show on all displays** is on for new installations. Dockie keeps your saved choice when upgrading. Turn it off to use only the primary display. When the dock is hidden, move the pointer to the bottom center of the display you want. In a full-screen Space, hold it there briefly.

## Customize the dock and app switcher

The **Appearance** group in the Settings sidebar has two pages. Each has its own on/off switch, theme, icon size, magnification and app name settings. With the Riverbank theme, you can also show or hide the boat on each page. Move the pointer over the preview icons to try your settings.

Click **Browse** to open the gallery or press **⌘F** to search. Try a name, a description like `sleeping cat` or a Vietnamese name without accents like `dien bien`. Use **All Categories** to narrow the results. Typing leaves the current theme in place. Click a thumbnail to apply it, or press Return to apply the first match. The arrows step through matching themes and wrap around. Click **Done** to return to the appearance controls.

- **Dock** starts on. If Dockie was replacing the macOS Dock, turning this off restores it. Turning it back on reapplies your replacement preference.
- **App Switcher** starts off. Turn it on to style the full Command+Tab panel, even when the dock is off. Its notification badges are independent of the dock’s badges.

Enable Dockie in **System Settings → Privacy & Security → Accessibility**. The switcher needs no Screen Recording access. If Accessibility is off, macOS shows its standard switcher.

Drag **Icon size** in **Appearance → App Switcher** to resize the icons, gaps and panel together. The row shrinks further when necessary to fit the display. **Magnify selection** makes the other icons smaller. **Show selected app name** places the name under the selected icon. Animated themes follow the macOS **Reduce Motion** setting.

- At **128 pt**, Dockie follows the native switcher. macOS controls app order, shortcuts and clicks.
- At **56–127 pt**, Dockie handles Command+Tab and displays a compact row on the screen containing the pointer. Dockie remembers recent app activations in memory while the switcher is enabled. The initial order can differ from macOS. If Dockie cannot handle the shortcut, the native panel size remains in use.

Hold Command and press Tab to advance or Shift+Tab to go back. Release Command or click an icon to switch. Press Escape to cancel.

On the first launch after upgrading, Dockie copies your previous switcher appearance from the dock. You can then change either page independently.

Dockie appears in Command+Tab while its Settings or Welcome window is open, even if **App Switcher** is off. When both windows are closed, Dockie leaves the switcher and stays available in the menu bar.

## Arrange widgets

In **Settings → Widgets**, select a workspace. **In Use** follows its dock order. **Available** lists the other widgets. Click a section’s arrow to collapse or expand it. Use **Add** or **Remove** even when the dock is off. Each workspace remembers widget sizes.

With the dock enabled, drag a preview to the dock to place it. Drag a widget along the dock to reorder it or off the dock to remove it. The two sections update when you drop the widget. Press Escape to cancel.

## Copy a recent screenshot

Open **Screen Capture** and find the screenshot under **Recent**. Click the copy icon in its upper-right corner to copy the full-resolution image. A green checkmark confirms the copy. This works even when **Copy screenshots to the clipboard** is off.

Click elsewhere on the thumbnail to open it, or drag it to another app as a file.

## Control media

The **Music** widget is now **Media**. It keeps its position and size in each workspace. Dockie checks which regular apps have an active audio output, including apps outside the music and video categories. It reads process information without recording audio. Short alerts are usually ignored. An app that keeps an output stream open during silence can still appear active.

- Hover over the default three-cell widget to reveal **Previous**, **Play/Pause** and **Next**. The two-cell size shows Play/Pause and Next. The four-cell size keeps all three controls visible. Click the artwork or title to open the panel at any size.
- Click **Pause** and the button immediately offers **Play**, on both the dock and the open panel. Dockie checks for the change in the background. If the player ignores the command or macOS sends it elsewhere, the button returns to the observed state. After a confirmed pause, the widget keeps the app available to resume until it quits or the source changes.
- Use the menu at the top of the panel to follow a specific app until it quits or you select **Automatic**. Automatic mode follows newly active sources. Click the refresh arrow to check immediately.
- Click the title or artwork **inside the panel** to bring the app forward. If Dockie finds multiple eligible browser tabs, use the overlapping squares to choose which title to show. Clicking that title focuses the matching tab if it is still open.

Apple Music, Spotify, VLC and QuickTime support direct controls with **Automation** access. Drag the progress bar to seek when the player provides a duration. Other apps use macOS media keys with **Accessibility** access. Choosing an app or tab changes what Dockie shows. The system sends media keys to its active player, which can be a different app.

Safari can keep its audio output open after you pause. With **Accessibility** access, Dockie checks for the audio indicator in Safari’s toolbar, including when a background tab is playing. This check reads toolbar control identifiers only. If the toolbar is unavailable, Dockie falls back to macOS audio activity.

Without track details, Dockie shows the app name and playback status. For Safari and supported Chromium browsers, Automation allows Dockie to check tab URLs and request titles for recognized media sites. Tab selection is an estimate. Dockie skips identifiable private windows, but Safari does not reliably identify them. Leave browser Automation off if you prefer to display only the browser name. Firefox and Zen use the visible window title for recognized media sites.

## Full-screen apps and AI usage

Dockie hides in full-screen spaces. Hold the pointer at the bottom edge to bring the dock back. During full-screen playback that covers the screen, Dockie also suppresses notification bounces.

Add **AI Usage** in **Settings → Widgets** to check usage and reset times through installed, signed-in Claude Code and Codex tools. Dockie processes their usage responses locally. The tools contact their own services.

## Updates

Go to **Settings → General → Updates** to choose whether Dockie asks first, installs automatically, or skips checks. You can always use **Check Now**. Dockie checks public, stable [GitHub releases](https://github.com/DoanNguyenTrong/dockie/releases). [Dockie 1.3.2](https://github.com/DoanNguyenTrong/dockie/releases/tag/v1.3.2) is signed with an Apple Development certificate and has not been notarized.

Before installing a newer version, Dockie checks the signing identity, bundle identifier and version. If the running copy cannot install updates, Dockie offers a link to the release for manual installation. Once you are running Dockie 1.3.3 or later, a completed text-only transcript stays available in **Recordings** across in-app updates. Dockie transfers the result directly to the new process in memory. Installation waits while you are recording, while a recording is being finalized or while transcription work is pending.

To prepare a release, run `./build.sh` followed by `./tools/package-update.sh`. Packaging requires a certificate-signed `build/Dockie.app`. Set `SIGN_ID` when building to select the signing identity. The script creates and verifies `build/Dockie-<version>.zip`. Publishing is a separate manual step. Pair a tag such as `v1.3` with `Dockie-1.3.zip`. Three-part versions such as `v1.3.2` pair with `Dockie-1.3.2.zip`.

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
Tests/run.sh Tests/AppearanceTests.swift
Tests/run.sh Tests/ThemeSearchTests.swift
Tests/run.sh Tests/DisplayTests.swift
Tests/run.sh Tests/WidgetSectionsTests.swift --drag
Tests/run.sh Tests/MediaSourcesTests.swift
Tests/run.sh Tests/MediaTests.swift
Tests/run.sh Tests/MusicTileTests.swift
Tests/run.sh Tests/MediaInteractionTests.swift --render
Tests/run.sh Tests/PlayerTests.swift
Tests/run.sh Tests/UpdaterTests.swift
Tests/TinyASR.sh
Tests/AppleSpeech.sh
Tests/run.sh Tests/SpokenLanguageDetectorTests.swift
Tests/run.sh Tests/AutoLanguageTests.swift
Tests/run.sh Tests/DiscardAudioTests.swift
Tests/run.sh Tests/LiveAudioTests.swift
Tests/run.sh Tests/LiveTinyASRTests.swift
Tests/run.sh Tests/LiveAppleSpeechTests.swift
Tests/QuickAccess.sh
Tests/run.sh Tests/SwitcherLayoutTests.swift
Tests/run.sh Tests/SwitcherOrderTests.swift
Tests/run.sh Tests/CompactSwitcherTests.swift
Tests/run.sh Tests/VoicePanelTests.swift
```

Run the UI checks in a logged-in graphical session. Use `Tests/run.sh Tests/IntegrationTests.swift --windows` to check that opening and closing Dockie windows updates the app’s visibility in Command+Tab. Use `Tests/QuickAccess.sh --render` to render sample app rows for each theme and icon size extremes in `build/app-switcher/`. To verify window stacking, enable app names on the App Switcher page, hold Command+Tab and check that only one name appears below the selected icon. The isolated previews omit the underlying system panel. Run `Tests/run.sh Tests/VoicePanelTests.swift --render` for English and Vietnamese transcript previews in `build/voice-panel/`.

Speech tests use macOS voices. The Apple test skips recognition if no English model is installed and never initiates a download.
