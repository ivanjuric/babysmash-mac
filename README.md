# BabySmash for Mac · Hrvatski / English

Open **BabySmash.app**, choose **Hrvatski** or **English**, then click **Start playing**. The app remembers the play language. Keys make letters, numbers and smiling shapes. Click for a shape or drag to paint. Speech is on at first launch. Choose giggles or silence in Settings.

This family edition builds on [James Montemagno’s native Swift port](https://github.com/jamesmontemagno/babysmash-mac) of [Scott Hanselman’s BabySmash](https://github.com/shanselman/babysmash). If English is enough, the existing Mac port has a [prebuilt ZIP](https://github.com/jamesmontemagno/babysmash-mac/releases/latest). Its v0.0.6 release includes ten interface languages. This edition adds Croatian gameplay and a Croatian interface, and ships English and Croatian play packs.

## Screenshots

Croatian keyboard play with **Č**, **Ž** and **3** in the Underwater theme.

![Croatian letters and a number surrounded by colorful smiling shapes on a deep blue background.](docs/screenshots/croatian-play.png)

Choose **Hrvatski** on the welcome screen and click **Započni igru** to start.

<img src="docs/screenshots/welcome-hr.png" width="800" alt="The Croatian welcome screen with the play language selector, keyboard instructions and start button.">

## Parent controls

| Action | How |
| --- | --- |
| Open settings | **⌥S** (Option–S) |
| Quit | **⌥⌘Q** (Option–Command–Q), then confirm |
| Alternate spoken languages | Open **Settings → Language → Bilingual Mode** and choose the second language |
| Discover every letter on any keyboard | Enable **Explore the alphabet with any letter key**. Each letter key draws from the full play alphabet, including Croatian DŽ, LJ and NJ. |
| Use the typed letter | Leave alphabet exploration off. Select a Croatian keyboard in macOS for direct access to č, ć, đ, š and ž. |
| Change the interface language | In macOS **System Settings → General → Language & Region → Applications**, set BabySmash to Croatian or English, then reopen it. The play language is selected separately inside the game. |

With **Bilingual Mode** on, the game alternates between Croatian and English as your child plays.

<img src="docs/screenshots/bilingual-settings.png" width="592" alt="Language settings showing Hrvatski as the play language and English as the secondary language with bilingual mode on.">

The full-screen play window consumes ordinary keys. **Settings → Baby Safety → Block System Keys** adds protection against shortcuts such as ⌘Tab and requires macOS Accessibility permission. macOS retains control of hardware buttons and some system gestures. Another way to bring up the exit confirmation is to tap the period key twenty times within ten seconds.

Speech uses the selected language’s macOS voice. If a voice is missing, add it under **Accessibility → Read & Speak** (called **Spoken Content** on older releases). The game can also be played silently.

## Add a play language or a picture alphabet

1. Copy [en.babysmash.json](babysmash/Resources/Languages/en.babysmash.json) and name your copy something like `pictures.babysmash.json`.
2. Give it a unique `id`, a picker `name`, and the BCP 47 `voice` tag for pronunciation. Edit `letters`, `digits`, and `pronunciations`. Each array item is a complete display string. For example, `"Ж"`, `"DŽ"`, and `"👨‍👩‍👧‍👦"` each occupy one entry.
3. For a picture keyboard, set `"keyMap": {"f": "👨‍👩‍👧‍👦", "s": "☀️"}` and add `"👨‍👩‍👧‍👦": "family"` and `"☀️": "sun"` to `pronunciations`. Include the pictures in `letters` for alphabet exploration and automatic play. Exact mappings take precedence over lowercase mappings.
4. Translate the nine shape names and the palette. The `form` of each shape selects an adjective from `colors`. Change `shapePhrase` to order `{color}` and `{shape}`. The [Croatian pack](babysmash/Resources/Languages/hr.babysmash.json) produces *crveni krug*, *crvena zvijezda* and *crveno srce*. Optional `words` are spoken when typed in sequence.
5. In **Settings → Language → Open language packs folder**, put the file in the folder that opens. Quit and reopen BabySmash, then choose its name. The folder is `~/Library/Application Support/BabySmash/Languages/`. A user pack with an existing ID overrides that pack. Remove the file and relaunch to revert.

To bundle a new play pack with the source, put it next to the English and Croatian JSON files and rebuild. The app discovers the packs automatically. To also translate parent controls, add the locale to the Xcode string catalog at [Localizable.xcstrings](babysmash/Localizable.xcstrings).

## Build and test

The app targets macOS 14 or newer. Use Xcode 26.2 or newer for the project and app icon. Open `babysmash.xcodeproj` and run the `babysmash` scheme, or build and test from Terminal.

```sh
xcodebuild -scheme babysmash -configuration Release -destination 'generic/platform=macOS' -derivedDataPath .build build
open .build/Build/Products/Release/BabySmash.app
xcodebuild -scheme babysmash -destination 'platform=macOS' -derivedDataPath .build test
```

The local build is ad-hoc signed. It has its own bundle identifier and preferences. The [original BabySmash license](babysmash/Resources/BabySmash-Original-License.txt) is included in the app.
