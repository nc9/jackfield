<img src="docs/icon.png" width="96" alt="Jackfield icon: a patch panel with one orange cable">

# Jackfield

A tiny macOS menu bar app that keeps a ranked list of preferred **audio outputs**, **microphones** and **cameras**, and makes the highest-ranked connected device the default. Privacy switches turn every mic, or all sound, off in one click.

Formerly AudioRank: the first launch carries your rankings over from `com.nik.audiorank`.

The itch: every time AirPods reconnect, macOS makes them the default *microphone* too. That drops them into the Bluetooth headset profile (16–24 kHz mono), and music sounds like a phone call. Jackfield puts the mic back on your desk mic and leaves the AirPods as output.

<img src="docs/screenshot.png" width="380" alt="Jackfield popover: current output and microphone with volume, input level meter and ranked device lists">

## What it does

- Keeps one ranked list for outputs and one for microphones. Devices are remembered by their CoreAudio UID, so a disconnected device keeps its place.
- When a device connects or disconnects, or macOS auto-switches right after one does, Jackfield sets the default to the highest-ranked available device.
- A switch you make yourself at any other time (in Sound settings, Control Center or an app) is left alone until the next connect or disconnect.
- **Never auto-select** marks a device that is never picked automatically, for example the AirPods mic. You can still choose it by hand.
- Newly seen devices go to the bottom of the list, so a new device never takes over.
- Cameras: the top-ranked connected camera becomes the system preferred camera, which FaceTime and apps using the system camera follow. A badge shows when a camera is in use.
- **Mics off** mutes every input device (or zeroes its gain when it has no mute), and **Sound off** does the same for outputs. Devices that cannot be silenced are listed in red. Turning a switch off restores only what Jackfield changed, even after a restart.
- Popover UI:
  - The current output and microphone are shown as cards, with a volume or input-gain slider when the device has one.
  - A live input level meter runs while the popover is open. It stays off for Bluetooth mics, because opening one drops the headset to call quality.
  - AirPods and other Bluetooth headphones show left, right and case battery levels.
  - Under each card, the other connected devices are listed in priority order. Click one to use it now.
- Settings window (gear button or ⌘,):
  - **Devices**: one ranked list each for outputs, microphones and cameras. Drag rows or use the arrows to reorder. Select a device to rename it, mark it never auto-select, use it now or forget it.
  - **General**: open at login, auto-switch by priority, menu bar icon, a shortcut to macOS Sound settings.
  - **Privacy**: the Mics off and Sound off switches, and any device they cannot silence.

<img src="docs/settings.png" width="560" alt="Jackfield settings, Devices tab: ranked output list with move, rename and never auto-select controls">
  - The menu bar shows the Jackfield mark, or the current output (AirPods, display, speakers) if you pick that in Settings. It turns into a crossed-out mic or speaker while a privacy switch is on.
- It reacts to CoreAudio property listeners instead of polling: 0% CPU when idle and about 25 MB of memory.

## Install

Requires macOS 13+ and the Xcode command line tools (`swiftc`).

### Homebrew

```sh
brew tap nc9/tap
brew trust nc9/tap
brew install jackfield
ln -sfn "$(brew --prefix)/opt/jackfield/Jackfield.app" ~/Applications/Jackfield.app
open ~/Applications/Jackfield.app
```

Homebrew builds it from source, so there is no download for Gatekeeper to block. `brew trust` is needed once: Homebrew won't load a third-party tap until you trust it. Turn on **Open at login** in Settings › General.

Upgrade with `brew upgrade jackfield`, then quit and reopen Jackfield. Each build is ad-hoc signed, so macOS may ask for microphone, camera and Bluetooth access again.

### From source

```sh
git clone https://github.com/nc9/jackfield ~/Projects/Jackfield
cd ~/Projects/Jackfield
./build.sh
```

`build.sh` compiles `~/Applications/Jackfield.app` (ad-hoc signed) and installs a LaunchAgent (`com.nc9.jackfield`), so it starts at login. The agent restarts the app after a crash but not after **Quit**. Use `./build.sh --no-load` to build without installing the agent.

### Uninstall

Quit Jackfield, then:

```sh
launchctl bootout gui/$(id -u)/com.nc9.jackfield
rm -f ~/Library/LaunchAgents/com.nc9.jackfield.plist
rm -rf ~/Applications/Jackfield.app       # app or Homebrew link
brew uninstall jackfield                  # Homebrew installs only
defaults delete com.nc9.jackfield
```

## Notes

- Preferences live in `defaults read com.nc9.jackfield`.
- Every automatic switch is logged to `~/Library/Logs/jackfield.log`.
- Setting the default output also sets the system (alert sound) output.
- Battery levels come from IOBluetooth's private `batteryPercent*` properties, which are what Control Center reads. They are refreshed when the popover opens and every 30 s while it stays open.
- The first time the popover opens, macOS asks for microphone access (for the meter) and Bluetooth access (for battery levels). With an ad-hoc signed build, macOS may ask again after each rebuild.
- The app icon source is `Resources/icon.svg`; `Resources/make-icon.sh` rebuilds `Jackfield.icns`.
- On first run, mics are seeded with USB and built-in mics first and any AirPods mic set to never auto-select. Outputs start with the current default first.

## Similar apps

- [AudioPriorityBar](https://www.producthunt.com/products/audioprioritybar): free, MIT, the same idea with separate lists for headphones, speakers and mics.
- [SoundAnchor](https://mac.softpedia.com/get/Audio/SoundAnchor.shtml), [AudioWrangler](https://apps.apple.com/us/app/audiowrangler/id1565701763), [Audio Switchboard](https://apps.apple.com/app/id6761267361): paid, Mac App Store.
- [MicGuard](https://github.com/karakaya/MicGuard): locks one preferred input and output device.

## License

MIT
