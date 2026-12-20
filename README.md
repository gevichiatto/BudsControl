<div align="center">

# BudsControl

**Control your Samsung Galaxy Buds from the Mac menu bar.**

Battery levels, earbud placement and one-click noise control switching for Galaxy Buds2 Pro on macOS — no phone required.

[![CI](https://github.com/gevichiatto/BudsControl/actions/workflows/ci.yml/badge.svg)](https://github.com/gevichiatto/BudsControl/actions/workflows/ci.yml)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5.10%2B-orange)
![License](https://img.shields.io/badge/license-MIT-blue)

<img src="docs/panel-light.png" width="300" alt="BudsControl panel, light appearance">&nbsp;&nbsp;
<img src="docs/panel-dark.png" width="300" alt="BudsControl panel, dark appearance">

</div>

## Why

macOS treats Galaxy Buds as a plain Bluetooth headset. Noise canceling and ambient sound live in Samsung's Galaxy Wearable app, which only runs on Android, so on a Mac you are stuck with whatever mode the earbuds were last left in — or with touch gestures, if you have not turned them off.

BudsControl speaks the earbuds' own control protocol over Bluetooth and puts those settings one click away.

## Features

- 🎧 **Noise control** — switch between noise canceling, ambient sound and off.
- 👆 **Touch controls** — lock or unlock the touchpad with a switch; your per-gesture settings are kept.
- 🔋 **Battery** — left, right and case, with color-coded gauges.
- 👂 **Placement** — see whether each earbud is in your ear, out, or in the case.
- ⚡️ **Appears on connect** — the menu bar icon shows up only while the Buds are connected and disappears when they disconnect.
- ⚠️ **Explains blocked modes** — the earbuds silently refuse noise control when only one earbud is worn (unless *Noise controls with one earbud* is enabled); BudsControl tells you why.
- 🌍 English and Brazilian Portuguese, light and dark appearance.

<img src="docs/panel-one-earbud.png" width="300" alt="Warning shown when only one earbud is worn" align="right">

## Requirements

- macOS 14 Sonoma or later (developed on macOS 27)
- Swift 5.10+ toolchain: Xcode or just the Command Line Tools (`xcode-select --install`)
- Galaxy Buds2 Pro

Other models that use the same protocol (Buds Pro, Buds2, Buds Live) will probably connect and show battery levels, but they have only been tested with Buds2 Pro, and their status layouts differ.

<br clear="right">

## Install

```sh
git clone https://github.com/gevichiatto/BudsControl.git
cd BudsControl
scripts/install.sh
```

This builds a release `.app`, installs it to `~/Applications`, and registers a LaunchAgent so it starts at login and waits in the background. Allow Bluetooth access when macOS asks.

To remove everything:

```sh
scripts/uninstall.sh
```

## Usage

Connect your Buds as usual. A few seconds later an earbuds icon appears in the menu bar — click it.

| | |
|---|---|
| **Noise control** | Click a mode. The menu bar icon changes to an ear while ambient sound is on. |
| **⚙︎ Settings** | Reconnect, toggle *Open at Login*, or quit. Quitting keeps the app closed until the next login. |

> [!TIP]
> If modes do nothing with a single earbud, enable **Noise controls with one earbud** once in Galaxy Wearable (on an Android phone). The setting is stored on the earbuds, so it carries over to the Mac.

## How it works

```
system_profiler ──(poll 4 s)──▶ DeviceDiscovery ──▶ BudsController ──▶ SwiftUI panel
                                                        ▲   │
                       DeviceStatus ◀── FrameDecoder ◀──┘   ▼ Message.setNoiseControl
                                         ControlChannel (IOBluetooth RFCOMM)
```

**Protocol.** Galaxy Buds expose a Samsung SPP service (UUID `2e73a4ad-332d-41fc-90e2-16bef06523f2`) over RFCOMM. Messages are framed as:

```
0xFD │ header (size: 10 bits, flags) │ id │ payload │ CRC-16/XMODEM │ 0xDD
```

| ID | Direction | Meaning |
|---|---|---|
| `0x60` | Buds → Mac | Status update: battery, placement |
| `0x61` | Buds → Mac | Extended status: full state, sent when the channel opens |
| `0x77` | Buds → Mac | Noise control mode changed |
| `0x78` | Mac → Buds | Set noise control mode (`0` off, `1` noise canceling, `2` ambient) |

**macOS quirks worth knowing.** Two IOBluetooth behaviors shaped the design:

1. Calling `IOBluetoothDevice.pairedDevices()` or `register(forConnectNotifications:)` leaves the process with stale device objects that report `isConnected() == false`, after which the control channel never opens. BudsControl never calls them; it polls `system_profiler -json` (~90 ms, off the main thread) to detect the headset.
2. An SDP query filtered by service UUID never completes, so the app queries all services and picks the Samsung one.

IOBluetooth also never shows the Bluetooth permission prompt (it just reports everything as disconnected), so the app creates a `CBCentralManager` at launch to ask for it.

## Project layout

```
Sources/
├── BudsProtocol/          Pure Swift, no dependencies; fully unit tested
│   ├── Message.swift        message ids, framing, encoding
│   ├── FrameDecoder.swift   stream reassembly, resync, CRC validation
│   ├── DeviceStatus.swift   status decoding and merging
│   └── CRC16.swift
└── BudsControl/           The menu bar app
    ├── App/                 lifecycle, BudsController (state), preview renderer
    ├── Bluetooth/           permission, discovery, RFCOMM control channel
    ├── UI/                  status item, SwiftUI panel and components
    └── Support/             logging, login item, localized strings
Tests/BudsProtocolTests/   tests built from frames captured from real earbuds
scripts/                   build, install, test, screenshots
```

## Development

```sh
swift build                      # debug build
scripts/test.sh                  # run tests (works with Command Line Tools only, too)
scripts/build-app.sh             # assemble build/BudsControl.app
scripts/render-screenshots.sh    # regenerate the images in docs/
```

Logs go to the unified logging system:

```sh
/usr/bin/log stream --level debug --predicate 'subsystem == "io.github.gevichiatto.BudsControl"'
```

## Troubleshooting

| Symptom | Fix |
|---|---|
| Icon never appears | Make sure the Buds are connected in Control Center › Bluetooth. Check *System Settings › Privacy & Security › Bluetooth* allows BudsControl. |
| Stuck on *Connecting…* | Another device (e.g. the phone's Galaxy Wearable app) may hold the control channel. Close it or turn off the phone's Bluetooth, then choose *Reconnect*. |
| A mode switches back to *Off* | Only one earbud is in your ear — see the tip above. |

## Acknowledgements

The protocol details — message ids and status layouts — come from the excellent [Galaxy Buds Client](https://github.com/timschneeb/GalaxyBudsClient) by Tim Schneeberger, and were verified against a real Buds2 Pro. No code from that project is included.

## Disclaimer

BudsControl is an independent project, not affiliated with or endorsed by Samsung. *Galaxy Buds* and *Galaxy Wearable* are trademarks of Samsung Electronics Co., Ltd. Use at your own risk.

## License

[MIT](LICENSE)
