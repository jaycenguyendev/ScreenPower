# ScreenPower

A small, free macOS menu bar app that puts every display under one power panel:

- **BlackOut**: turn a display fully off. It leaves the layout, windows move to the remaining displays,
  the monitor gets no signal and the GPU stops drawing it.
- **Brightness & Sync**: hardware brightness for MacBook displays (`DisplayServices`) and external
  monitors (`DDC/CI`, with automatic software gamma fallback). Optionally keep external monitors in step
  with the MacBook brightness (including the keyboard brightness keys) while remembering each monitor's offset.
- **Sharp HiDPI scaling**: Retina-style rendering on 1440p and 4K monitors, with a slider for how large
  text and UI look. Flexible HiDPI adds a size every 16 points.

No network access, no telemetry, no account.

<p align="center">
  <img src="docs/screenshot-light.png" width="380" alt="ScreenPower menu, light">
  <img src="docs/screenshot-dark.png" width="380" alt="ScreenPower menu, dark">
</p>

**Requirements:** an Apple Silicon Mac (M1 or later) and macOS 14 Sonoma or later.

## Install

1. Download **[ScreenPower.dmg](https://github.com/jaycenguyendev/ScreenPower/releases/latest/download/ScreenPower.dmg)** (latest release, see the
   [Releases page](https://github.com/jaycenguyendev/ScreenPower/releases/latest)), open it and drag
   **ScreenPower** onto the **Applications** folder in the window that opens.
2. ScreenPower is ad-hoc signed and not notarized, so macOS blocks the first launch. Click **Done**, then
   **Open Anyway** in **System Settings → Privacy & Security**, or run
   `xattr -dr com.apple.quarantine /Applications/ScreenPower.app`.
3. Click the bolt icon in the menu bar. Turn on **Launch at login** in **Settings** if you want it there after every restart.

To check a download, compare `shasum -a 256` with the `.sha256` file on the release.

Website: https://screenpower.vercel.app

### Build from source

```bash
brew install xcodegen
make install    # Release build copied to /Applications/ScreenPower.app
```

**Updating:** quit ScreenPower (use **Power All On & Quit** if a display is off), then install the new version over the old one.

## Using it

Each connected display gets a card in the menu:

- **Power key** (the round ⏻ button): turns the display off. ScreenPower never turns off the last visible display.
  Turned-off displays are listed under **Powered off** with a **Power On** button.
- **Screen size** (the `27" ▾` next to the resolution): some monitors report the wrong size.
  Pick the real diagonal so PPI and the **Recommended** size are right.
- **Brightness slider**: adjusts native brightness on built-in/Apple displays and hardware DDC/CI backlight
  on external monitors (falling back to software gamma dimming if the monitor doesn't respond to DDC).
  With **Sync brightness across displays** enabled, adjusting the primary display (built-in display when online,
  including macOS/Apple keyboard brightness keys, or the Main external display otherwise) moves all secondary
  displays in lockstep. Dragging any secondary display's slider adjusts only that display and remembers its
  offset (`+15%`, `-10%`, etc.) relative to the primary display; click the offset pill to reset it to `0%`.
- **UI size slider**: every HiDPI size macOS offers for that display, from the largest text (left)
  to the most space (right). It applies when you release the knob. **Recommended** picks about
  110 points per inch, what macOS aims for on external displays (looks like 2560×1440 on 27").
- **Display details**: what the display reports about itself: name and manufacturer (with the EDID
  hardware ID, e.g. `GSM5B3F`, to look up the exact model), native resolution and aspect ratio, current mode,
  size and PPI, maximum refresh rate, color gamut (sRGB, Display P3, Adobe RGB…) and gamma, peak brightness,
  and manufacture date when given. Panel type (IPS, VA, OLED) isn't part of EDID, so it's only named for
  Apple's built-in displays.
- **Flexible HiDPI → Enable…**: adds a size every 16 points, from native down to half
  (81 sizes on a 1440p panel, 121 on 4K). macOS asks for your administrator password; the display blinks
  for about a second while it reloads. **Disable…** removes them again.

| Keys  | Action                                 |
|-------|----------------------------------------|
| ⌃⌥⌘0  | Turn all displays on                   |
| ⌃⌥⌘B  | Turn off the display under the pointer |

Hotkeys need no Accessibility permission. **Quit** leaves turned-off displays off; **Power All On & Quit**
turns them back on first. With **Keep powered-off displays off after restart**, ScreenPower turns remembered
displays off again when it launches.

### Which size should I pick?

macOS draws HiDPI at exactly 2× the "looks like" size and then fits that onto the panel.
Sizes that fit with a whole ratio are pixel-perfect:

| Panel | Pixel-perfect sizes | Notes |
|---|---|---|
| 1440p (e.g. 27" 2560×1440) | 1280×720 (1:1), **2560×1440 (2:1)** | Sizes in between are scaled by a fraction and look softer on ~109 PPI panels. |
| 4K (3840×2160) | **1920×1080 (1:1)**, 3840×2160 | At ~140–160 PPI fractional sizes such as 2560×1440 still look sharp. |

For bigger text without losing sharpness, keep a pixel-perfect size and enlarge text in apps
(⌘+, or System Settings → Accessibility → Display → Text size).

## Getting a display back

- ScreenPower running: **Power On** in the menu, or press ⌃⌥⌘0.
- ScreenPower not running: open ScreenPower, or unplug and replug the display's cable, or restart the Mac.
- Nothing lit at all (e.g. the other monitor was unplugged while ScreenPower wasn't running):
  replug the turned-off display's cable, or hold the power button to restart.

If a Flexible HiDPI override misbehaves, remove it and replug the cable (or restart):

```bash
sudo rm /Library/Displays/Contents/Resources/Overrides/DisplayVendorID-<vendor>/DisplayProductID-<product>
```

## Uninstall

1. In ScreenPower, click **Disable…** on every display with Flexible HiDPI on, then **Power All On & Quit**.
2. Delete `/Applications/ScreenPower.app` and optionally run `defaults delete com.screenpower.app` and remove `~/Library/Application Support/ScreenPower`.

## Privacy and safety

- No networking code: ScreenPower never connects to the internet.
- It uses private macOS APIs (SkyLight, CoreDisplay) to turn displays off and reach hidden display modes.
  They are loaded at runtime, so if a macOS update removes one the matching feature disappears instead of the app crashing.
- The only thing written as root is the display override file, after you enter your password. See [SECURITY.md](SECURITY.md).
- It is not sandboxed, which is also why it cannot be on the Mac App Store.

ScreenPower is provided as is, without warranty (see [LICENSE](LICENSE)).

## Development

```bash
brew install xcodegen   # once
make run                # generate the Xcode project, build and launch "ScreenPower Dev"
make test               # unit tests (pure logic only; they never touch your displays)
make install            # Release build copied to /Applications
make release            # dist/ScreenPower-<version>.dmg, .zip and .sha256, like the GitHub release
make probe              # read-only report: displays, HiDPI sizes, override files
make icon               # re-render the app icon (scripts/make-icon.swift)
make logs               # live log stream
```

`ScreenPower.xcodeproj` is generated from `project.yml`. Debug builds are called **ScreenPower Dev**
(`com.screenpower.app.dev`), so they keep their own settings and never touch the installed app's.
To sign with your Apple Development certificate, copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig`
and set your Team ID.

Debug builds also accept commands from `scripts/debug-command.swift`, which drives the same code paths as the menu
and prints the app's state from the log:

```bash
swift scripts/debug-command.swift dump              # displays, HiDPI stops (* = SkyLight-only), records
swift scripts/debug-command.swift off 4             # also: on 4 | all-on | size 4 2304
WAIT=300 swift scripts/debug-command.swift hidpi-install 4   # waits for the password prompt
swift scripts/debug-command.swift blink 4           # soft reconnect; strand 4 rehearses a crash mid-blink
```

`<display>` is the display ID shown by `dump` or `make probe`, its UUID, or its name.

### Releasing

Tag the commit (`git tag v1.2.3`), run `VERSION=1.2.3 make release`, and upload the DMG, ZIP and
`.sha256` from `dist/` to a GitHub Release by hand.

The website in `docs/` deploys to https://screenpower.vercel.app automatically on every push to `main`
(Vercel project `screenpower`, output directory `docs`, configured in `vercel.json`). Pushes to other
branches get a preview URL. Download links use `releases/latest/download/ScreenPower.dmg`, so a new release needs no website change
(only the version in the hero badge). `make release` also writes that versionless `ScreenPower.dmg`; attach it to every release.

### How it works

| Feature | Mechanism |
|---|---|
| Turn off / on | SkyLight `SLSConfigureDisplayEnabled` in a `CGBeginDisplayConfiguration` transaction completed `.permanently`; disabled displays are found again through `SLSGetDisplayList`. |
| Confirmation | WindowServer's result codes can be wrong both ways, so every operation waits for the display reconfiguration callback to show the new state (no polling, 5–8 s timeout, no automatic retries). |
| Safety | Last-visible-display guard; other displays' modes restored if macOS moves them; if nothing visible is left for 5 s (20 s right after a wake, never while asleep), everything is turned back on. |
| UI size | CoreGraphics modes plus HiDPI modes only SkyLight lists (a 1440p panel natively has looks-like 1600, 1920 and 2560 HiDPI hidden this way), applied with `CGConfigureDisplayWithDisplayMode` or `CGSConfigureDisplayMode`. |
| Brightness & Sync | Built-in and Apple displays use `DisplayServices` (`DisplayServicesGetBrightness` / `DisplayServicesSetBrightness` and push notifications via `DisplayServicesRegisterForBrightnessChangeNotifications`). External monitors use VESA DDC/CI (VCP `0x10`) over Apple Silicon `IOAVService` I2C matched by IORegistry port token (with EDID fallback), falling back to per-display CoreGraphics gamma tables when DDC is unavailable. |
| Flexible HiDPI | `scale-resolutions` override at `/Library/Displays/Contents/Resources/Overrides/DisplayVendorID-%x/DisplayProductID-%x`, written as root via AppleScript, then a soft reconnect (off, then on) so macOS rebuilds the mode list. A marker in UserDefaults covers the blink: if ScreenPower dies with the display off, the next launch turns it back on (`.forAppOnly` doesn't do this on macOS 27; a display disabled that way stays off after the process dies). A file ScreenPower didn't write is backed up to `~/Library/Application Support/ScreenPower/OverrideBackups` and restored on Disable. |

Private symbols are resolved with `dlsym`, so if a macOS update removes one, the matching feature is hidden
instead of the app crashing. The app is not sandboxed and isn't meant for the App Store.
