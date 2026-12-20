# Hex for iOS: dictation widget

A WidgetKit widget for Hex plus the smallest host app that can carry it. The widget
puts a red hexagon mic on your Home Screen and Lock Screen. Tap it and Hex opens on
the record screen. Once you've saved a transcript, the widget also shows a short
snippet of it and the time you saved it.

A **Dictate with Hex** shortcut does the same from Back Tap, the Action Button,
Control Center, Siri or Spotlight. It stands in for desktop Hex's hotkey, because
double-tapping a volume button can't trigger an app on iOS. See
[Start dictating from anywhere](#start-dictating-from-anywhere).

> **Status: written on Windows, never compiled.** No Mac or Xcode was available, so
> this code has not been built and no `.ipa` exists yet. The first compile happens in
> the GitHub Actions macOS build, and that needs a push. Nothing has been pushed.

## Before pushing: pick the repo visibility

**Not decided yet.** The build runs on GitHub's macOS runners:

| Visibility | macOS Actions cost |
|---|---|
| Public | Free on standard GitHub-hosted runners |
| Private | Counts against your plan's included minutes at a **10x multiplier** for macOS. One build of roughly 5–8 minutes uses about 50–80 included minutes |

Check GitHub's current Actions billing page before deciding. The workflow runs when
you start it manually, and on pushes to `main` that change app code. To spend minutes
only on purpose, delete the `push:` trigger in `.github/workflows/build-ipa.yml`.

Nothing in this repo needs secrets, credentials, API keys, or a paid Apple account.

## What the widget does and doesn't do

| | |
|---|---|
| Home Screen | `systemSmall`, `systemMedium` |
| Lock Screen | `accessoryRectangular`, `accessoryInline` |
| Tap | Opens Hex on the record screen (`hexdictate://record`) |
| Content | Mic plus "Tap to dictate". After a save: snippet (up to 160 characters) and the time it was saved. Before any save, or without sharing: a clean empty state |
| Inline (one line above the clock) | Mic plus "Tap to dictate" only. There's no room for the transcript, and it would sit on an always-visible line |
| Tinted or clear Home Screen, Lock Screen | The mark switches to an outline and takes the tint. Text uses hierarchical styles so hierarchy survives monochrome rendering |
| Privacy | The snippet is marked `privacySensitive`, so the system can redact it on a locked device. The widget only gets the snippet, never the full transcript |
| Refresh | The app reloads the widget the moment it saves. Otherwise the timeline only changes at midnight ("2:41 PM" → "Yesterday" → "Dec 18"). Nothing reloads more often than every 15 minutes |

**It cannot record.** A widget is an app extension. It can't use the microphone or
run speech recognition, and it can't attach to the Hex web app or PWA. Its only
action is opening the host app.

**The host app is a placeholder.** It has no native recording yet. The record screen
opens the keyboard, and the keyboard's mic key does the dictation (Apple dictation).
Saving writes the snapshot and reloads the widget, so the whole widget path can be
tested today. Set `HEX_WEB_URL` (below) to add an "Open Hex on the web" link.

Out of scope: native recording (SpeechTranscriber/WhisperKit), a keyboard extension,
Live Activities, a custom Control Center control, and App Store submission.

## Start dictating from anywhere

Desktop Hex starts on a hotkey. **On iPhone, double-tapping a volume button can't
start Hex. iOS doesn't allow it for any third-party app.** There's no API that lets
an app catch volume-button presses system-wide, and Shortcuts has no volume-button
trigger. Watching for volume changes only works while the app is already open, and
App Review guideline 2.5.9 rejects apps that change what the volume buttons do. Hex
doesn't try to work around this.

Instead, Hex registers a **Dictate with Hex** App Shortcut (`App/DictateWithHexIntent.swift`).
Running it opens Hex on the record screen with the keyboard already up. Tap the
keyboard's mic key to talk. That one tap stays because apps can't start the keyboard's
dictation themselves. Once native recording is added, it can start on its own at this
step, since the app is in the foreground by then.

Everything below opens the app, so the iPhone has to be unlocked. If it's locked,
iOS asks for Face ID or the passcode first.

### Back Tap: double-tap the back of the iPhone

Works on iPhone 8 and later, including iPhone 15. Back Tap runs a shortcut from your
Shortcuts library, so add one first:

1. Install Hex and open it once. This is what registers its shortcut with iOS.
2. Open the **Shortcuts** app, go to the **Shortcuts** tab, and tap **+** at the top right.
3. Tap **Search Actions**, type `Hex`, and tap **Dictate with Hex**.
4. Check that the name at the top says **Dictate with Hex**. If it doesn't, tap it, choose **Rename**, and type `Dictate with Hex`. Tap **Done**.
5. Open **Settings → Accessibility → Touch → Back Tap → Double Tap**.
6. Under **Shortcuts**, choose **Dictate with Hex**.
7. With the iPhone unlocked, double-tap the back. Hex should open on the record screen.

If **Dictate with Hex** already shows up under Shortcuts in step 6, you can skip
steps 2–4. To use a triple tap instead, pick **Triple Tap** in step 5. A very thick
case can stop Back Tap from registering.

### Action Button

Only on iPhone 15 Pro, 15 Pro Max and newer models. The standard iPhone 15 and
15 Plus don't have one.

**Settings → Action Button**, swipe to **Shortcut**, tap **Choose a Shortcut**, and
pick **Dictate with Hex**.

### Control Center (iOS 18 and later)

Open Control Center and tap **+** at the top left, then **Add a Control**. Add the
**Shortcut** control from the Shortcuts section and choose **Dictate with Hex**.
This uses Apple's built-in Shortcut control; Hex doesn't ship a control of its own.

### Siri and Spotlight

Say "Dictate with Hex", or search "Dictate" in Spotlight. Both work after Hex has
been opened once.

## Layout

```
project.yml                   XcodeGen spec (app + widget targets, scheme)
App/                          Host app: home, record placeholder, deep links
  DictateWithHexIntent.swift  "Dictate with Hex" App Intent + App Shortcut
  AppRouter.swift             Shared route state (intent, deep link, UI)
  Info.plist, Hex.entitlements, Assets.xcassets (icon)
Widget/                       WidgetKit extension: provider, views, previews
  Info.plist, HexWidget.entitlements
Shared/                       Compiled into both targets
  TranscriptSnapshot.swift    What the widget reads (versioned, pre-trimmed)
  SharedStore.swift           App Group resolution, read/write, reload
  HexLink.swift               Deep link scheme and routes
  HexDesign.swift             Graphite palette, hexagon shape, record mark
scripts/make_app_icon.py      Regenerates the app icon (needs Pillow)
.github/workflows/build-ipa.yml  macOS build → unsigned IPA artifact
```

Settings in `project.yml`:

- `HEX_BUNDLE_ID` (`app.hexdictate.Hex`). The widget is `$(HEX_BUNDLE_ID).Widget`.
- `HEX_APP_GROUP` (`group.app.hexdictate.Hex`)
- `HEX_WEB_URL`: optional `https://` link to the live Hex web app. Empty by default, which hides the link.

## Build

### GitHub Actions (no Mac needed)

After you've picked a visibility and pushed:

1. Go to **Actions → Build unsigned IPA → Run workflow**, or push to `main`.
2. The job generates the project with XcodeGen and builds for device with code signing off.
3. It then ad-hoc signs the widget and the app with their entitlements. An unsigned binary has no entitlements, and SideStore reads the binary's entitlements to decide which App Groups to register. This step is what gives widget sharing a chance after sideloading.
4. It downloads as an artifact named `Hex-ipa-<commit>`. That's a zip with `Hex.ipa` inside.

If the build fails, a `build-log-<commit>` artifact has the full xcodebuild output.

### On a Mac (optional)

```sh
brew install xcodegen
xcodegen generate
open Hex.xcodeproj
```

Set your team under Signing & Capabilities for both targets, and don't commit it. The widget previews (`#Preview` for each of the four families, with and without a transcript) render in Xcode's canvas from `Widget/HexWidget.swift`.

## Sideload with SideStore (free Apple ID)

What you need: SideStore already installed and working on the iPhone, using its own setup guide (pairing file and its VPN/loopback connection). Developer Mode on (Settings → Privacy & Security → Developer Mode). iOS 17 or later.

1. Download the `Hex-ipa-<commit>` artifact on the iPhone, or on a computer and move it over. Unzip it to get `Hex.ipa`, and keep it in Files.
2. Open SideStore → **My Apps** → **+** → choose `Hex.ipa`.
3. If SideStore asks about app extensions, **keep them**. The widget *is* the extension, so removing it removes the widget.
4. Open Hex once. The home screen's **Widget → Sharing** row says whether this install can share data with the widget.
5. Add the widget. On the Home Screen: touch and hold, tap **Edit → Add Widget**, search for **Hex**. On the Lock Screen: touch and hold, **Customize → Lock Screen → widgets**.
6. Optional: set up Back Tap, the Action Button or Control Center. See [Start dictating from anywhere](#start-dictating-from-anywhere).

Free-account limits that apply:

- **7 days.** Sideloaded apps stop launching after 7 days unless SideStore refreshes them. Refresh in SideStore before then. The widget, Back Tap and every other trigger stop working along with the app.
- **3 active apps** per free Apple ID, and SideStore itself is one of them.
- **10 App IDs per 7 days.** Hex uses two: the app and the widget extension.

## App Groups under free re-signing

The widget reads the last transcript from the App Group container the app writes to.
Free sideloading changes the identifiers. Upstream AltStore's re-signing code, which
SideStore forked, appends your team ID to the bundle ID and to each App Group:

```
app.hexdictate.Hex          → app.hexdictate.Hex.<TEAMID>
group.app.hexdictate.Hex    → group.app.hexdictate.Hex.<TEAMID>
```

It also writes the final group IDs to an Info.plist key (believed to be `ALTAppGroups`).
This comes from reading `FetchProvisioningProfilesOperation.swift` and
`ResignAppOperation.swift` in altstoreio/AltStore `master`. It has not been checked
against SideStore's current branch, and not on a device.

So Hex never hardcodes the group. `SharedStore` tries, in order:

1. Groups listed in `ALTAppGroups` (app and extension Info.plist) and in the embedded provisioning profile that start with the declared group
2. The declared group from `HEX_APP_GROUP`
3. The declared group plus whatever suffix the bundle ID gained (`.<TEAMID>`)
4. Any other group the installer signed with

The first one `containerURL(forSecurityApplicationGroupIdentifier:)` accepts wins.

**If none work, nothing breaks.** The app keeps the transcript in its own sandbox and
shows **Sharing: Off**. The widget shows its empty state, and tapping it still opens
the record screen. Nothing force-unwraps the shared container.

## Verification status

| Check | Status |
|---|---|
| Swift compiles | **Not done.** Needs the macOS Actions build |
| Widget previews render | **Not done.** Needs Xcode or the Actions build |
| IPA produced | **Not done.** No build has run |
| Installs on an iPhone via SideStore | **Not done** |
| Lock Screen, StandBy, tinted and clear rendering | **Not done** |
| App Group survives SideStore re-signing | **Not done.** Check the Sharing row after install |
| "Dictate with Hex" shows up in Shortcuts, Siri and Spotlight on a sideloaded install | **Not done.** App Intents need no entitlements, so re-signing shouldn't affect them, but that hasn't been checked |
| Back Tap, Action Button and Control Center open the record screen, from cold launch and from the background | **Not done** |
| Plists, entitlements, `project.yml`, workflow YAML parse | Done on Windows (Python `plistlib` / PyYAML) |
| Swift syntax parse | Done on Windows with a tree-sitter Swift grammar. Parse only, no type-checking |
