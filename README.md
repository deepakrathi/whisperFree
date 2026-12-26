<p align="center">
  <img src="whisperFree/Assets.xcassets/AppIcon.appiconset/icon_256x256.png" width="128" alt="whisperFree icon">
</p>

<h1 align="center">whisperFree</h1>

<p align="center">
  Free, open-source dictation for Mac.<br>
  Hold <b>fn</b>, speak, and let go. Your words appear at your cursor.
</p>

<p align="center">
  <a href="https://github.com/deepakrathi/whisperFree/releases/latest"><b>Download</b></a> ·
  <a href="#build-it-yourself">Build it yourself</a> ·
  <a href="CONTRIBUTING.md">Contribute</a>
</p>

## What it does

- **Types into the app you're using.** Hold fn, talk, let go, and the text is pasted at your cursor.
- **Works on your Mac, not in the cloud.** Speech is turned into text by [whisper.cpp](https://github.com/ggml-org/whisper.cpp) running locally. Dictation needs no account and no internet.
- **Gives your clipboard back.** It borrows the clipboard to paste, then restores what you had copied.
- **Follows voice commands.** Start with "Jarvis" to open apps, websites and folders, or to search the web.

It currently understands English only.

## Install

1. Download the DMG from the [latest release](https://github.com/deepakrathi/whisperFree/releases/latest).
2. Open it and drag **whisperFree** to **Applications**.
3. Open the app. macOS will block it the first time, because Apple hasn't notarized it.
4. Go to **System Settings > Privacy & Security** and click **Open Anyway**.
5. Follow the setup screens. If macOS asks for a permission, the table below says why.

| Permission | Why it's needed |
| --- | --- |
| Microphone | To record your voice while you hold fn |
| Input Monitoring | To notice when you press fn in any app. It doesn't read or store what you type. |
| Accessibility | To paste the text into the app you're using |

If holding fn opens the emoji picker or Apple's own dictation, go to **System Settings > Keyboard** and set the 🌐 key to **Do Nothing**.

## Voice commands

> These are in the code but not in the 1.0 download. They'll be in the next release.

Hold fn and start with "Jarvis":

| Say | What happens |
| --- | --- |
| "Jarvis, open Slack" | Opens the app |
| "Jarvis, open GitHub in Chrome" | Opens the website in that browser |
| "Jarvis, open downloads" | Opens the folder in Finder |
| "Jarvis, search for Swift actors" | Searches Google |

Anything that doesn't start with "Jarvis" is typed as normal.

## Your privacy

- Your recordings and text are never uploaded. The app has no analytics and no server.
- Voice commands that open a website or search Google use your browser, like clicking a link would.
- **Recordings are kept.** Each one is saved in `~/whisperFree/Recordings` and is never deleted automatically. Delete them whenever you like.

## Build it yourself

You need a Mac and Xcode. The project was last saved with Xcode 27.3, and older versions may not open it.

1. Get the code:

   ```bash
   git clone https://github.com/deepakrathi/whisperFree.git
   cd whisperFree
   ```

2. Download the speech model (about 148 MB). It's too big to keep in the repo, and dictation won't work without it:

   ```bash
   curl -L -o whisperFree/ggml-base.en.bin \
     https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin
   ```

3. Open `whisperFree.xcodeproj` in Xcode.
4. Select the **whisperFree** target, open **Signing & Capabilities**, and choose your own team.
5. Press **⌘R** to run.

The app targets macOS 14.6 or later.

## Contributing

Everyone is welcome to use whisperFree, change it, and build on it. Bug reports, ideas and pull requests all help, including small ones.

Some ideas to start with:

- Let people add their own voice command names, instead of the fixed list in the code
- Support other languages, or let people choose a different Whisper model
- Add an option to delete old recordings automatically
- Let people pick a key other than fn
- Add tests for the voice command parser

[CONTRIBUTING.md](CONTRIBUTING.md) explains how the code is organised and how to send a pull request.

## License

whisperFree is released under the [MIT License](LICENSE). You can use, change and share it, including in commercial projects, as long as you keep the copyright notice.

It's built on [whisper.cpp](https://github.com/ggml-org/whisper.cpp) and OpenAI's [Whisper](https://github.com/openai/whisper) model. Their licenses are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Made by [Deepak Rathi](https://deepakrathi.github.io/).
