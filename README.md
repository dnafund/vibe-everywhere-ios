# Vibe Everywhere - iOS Companion App

iOS companion app for managing Claude AI sessions remotely. Chat with Claude, manage sessions, view agents and tasks — all from your iPhone.

## Features

- Chat with Claude AI sessions in real-time
- Create and manage multiple sessions
- Send photos and files to Claude
- View agents, tasks, and project status
- Push notifications for task completion
- WebSocket real-time updates
- Dark mode support

## Requirements

- iOS 17.0+ iPhone
- A running Vibe Everywhere companion server

## Quick Install (No Mac Required)

If you don't have a Mac with Xcode, you can install the pre-built IPA directly.

### Download

Download **[VibeEverywhere.ipa](./VibeEverywhere.ipa)** from this repo.

### Install on Windows PC

1. Download and install **[Sideloadly](https://sideloadly.io)** on your PC
2. Connect your iPhone to PC via USB cable
3. Open Sideloadly, drag the `VibeEverywhere.ipa` file into it
4. Enter your Apple ID (a free account works)
5. Click **Start** — the app will be installed on your iPhone
6. On iPhone: go to **Settings > General > VPN & Device Management**
7. Tap your Apple ID profile and tap **Trust**

### Install on Mac (without Xcode)

1. Download and install **[Sideloadly](https://sideloadly.io)** for macOS
2. Same steps as Windows above

### Important Notes

- The IPA must be re-signed with your own Apple ID via Sideloadly
- Free Apple IDs: app expires after **7 days** (just re-install to renew)
- Paid Apple Developer account ($99/year): app lasts **1 year**
- iTunes/Apple Devices app must be installed on Windows for Sideloadly to detect your iPhone

---

## Build From Source (Mac Only)

Requires macOS with Xcode 15+ installed.

### 1. Clone the repo

```bash
git clone https://github.com/dnafund/vibe-everywhere-ios.git
cd vibe-everywhere-ios
```

### 2. Open in Xcode

```bash
open CompanionMobile.xcodeproj
```

### 3. Configure signing

1. In Xcode, select the **CompanionMobile** target
2. Go to **Signing & Capabilities**
3. Change **Team** to your Apple Developer account (free account works)
4. Xcode will auto-generate a provisioning profile

### 4. Build & Run

1. Connect your iPhone via USB (or select a simulator)
2. Select your device in the Xcode toolbar
3. Press **Cmd+R** to build and run

### 5. Configure the app

Once the app launches:
1. Go to **Settings** tab
2. Enter your companion server URL (e.g., `http://192.168.1.100:3001`)
3. Enter username/password if authentication is enabled
4. Save settings

## Architecture

```
CompanionMobile/
├── App/              # App entry point, state management
├── Models/           # Data models (Session, Message, Agent, etc.)
├── Services/         # API client, WebSocket, notifications
├── Theme/            # Colors, typography, UI components
└── Views/            # SwiftUI views
    ├── Chat/         # Chat interface
    ├── Sessions/     # Session management
    ├── Agents/       # Agent monitoring
    ├── Tasks/        # Task tracking
    ├── Dashboard/    # Overview dashboard
    ├── Projects/     # Project browser
    ├── Settings/     # App configuration
    └── WebView/      # Embedded web views
```

## Troubleshooting

**"Untrusted Developer" on device:**
Go to Settings > General > VPN & Device Management > tap your developer profile > Trust

**Build fails with signing error:**
Make sure you selected a valid Team in Signing & Capabilities

**Can't connect to server:**
- Ensure server is running and accessible from your network
- Check the URL includes the port (e.g., `:3001`)
- Both devices must be on the same network (or use a tunnel)
