# Contributing to whisperFree

Thanks for wanting to help. You don't need to ask before fixing a bug or a typo. For a new feature or a big change, please [open an issue](https://github.com/deepakrathi/whisperFree/issues/new/choose) first, so we can agree on the idea before you spend time on it.

## Send a pull request

1. **Fork** the repo using the button at the top right of its GitHub page.
2. Clone your fork and create a branch:

   ```bash
   git clone https://github.com/YOUR-USERNAME/whisperFree.git
   cd whisperFree
   git checkout -b my-change
   ```

3. Follow [Run the app from the code](#run-the-app-from-the-code) to download the speech model and run the app.
4. Make your change and test it by dictating into another app.
5. Commit and push:

   ```bash
   git add path/to/the/files/you/changed
   git commit -m "Say what the change does"
   git push -u origin my-change
   ```

6. Open your fork on GitHub and click **Compare & pull request**. Send it to the `main` branch.

I review every pull request myself and may suggest changes before merging.

## Run the app from the code

You need a Mac and Xcode. The project was last saved with Xcode 27.3, and older versions may not open it.

1. In your copy of the project, download the speech model (about 148 MB). It's too big to keep in the repo, and dictation won't work without it:

   ```bash
   curl -L -o whisperFree/ggml-base.en.bin \
     https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin
   ```

2. Open `whisperFree.xcodeproj` in Xcode.
3. Select the **whisperFree** target, open **Signing & Capabilities**, and choose your own team.
4. Press **⌘R** to run.

The app targets macOS 14.6 or later.

## What makes a pull request easy to merge

- It does one thing. Two fixes are easier to review as two pull requests.
- It says what changed, why, and how you tested it.
- It includes a screenshot or short recording if the app looks different.
- It leaves out your signing team. Choosing your own team in Xcode changes `whisperFree.xcodeproj/project.xcproj`, so don't commit that line.
- It leaves out the speech model. `.bin` files are already ignored by Git.

## Keep it private by default

The main promise of whisperFree is that your voice stays on your Mac. Changes that upload audio or text, or add analytics, won't be merged.

## How the code is organised

Everything is in the `whisperFree` folder.

| File | What it does |
| --- | --- |
| `DictationController.swift` | Connects everything: fn pressed, record, transcribe, then type or run a command. Start here. |
| `FnKeyMonitor.swift` | Notices when fn is held, in any app |
| `AudioRecorder.swift` | Records the microphone and lists saved recordings |
| `Transcriber.swift` | Turns a recording into text with whisper.cpp |
| `TextInserter.swift` | Pastes the text and restores your clipboard |
| `CommandParser.swift` | Works out what a "Jarvis" command means. App, website and folder names are listed here. |
| `CommandRunner.swift` | Opens the app, website or folder |
| `ContentView.swift`, `RecordingsListView.swift` | The main window |
| `MenuBarView.swift` | The menu bar menu |
| `MicrophonePermissionView.swift`, `FnKeySetupView.swift` | The setup screens |

A good first change is to add a website to the `websites` list in `CommandParser.swift`.

## If fn stops working while you're developing

macOS ties permissions to the exact app you built, so a new build can lose them. Open **System Settings > Privacy & Security**, remove whisperFree from **Input Monitoring** and **Accessibility**, then run the app and allow it again.

## Be kind

Be respectful and assume good intentions. I may remove comments that insult or harass people.

## License of your contributions

By sending a pull request, you agree that your contribution is released under the same [MIT License](LICENSE) as the project.
