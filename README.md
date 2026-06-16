# Over Pour

A Garmin Connect IQ watch app for creating and running pour-over coffee recipes on your Fenix 7S.

## Prerequisites

1. **Java 11** — required by the Connect IQ SDK
   ```bash
   # via SDKMAN
   curl -s "https://get.sdkman.io" | bash
   sdk install java 11.0.21-tem
   ```

2. **Garmin Connect IQ SDK** — download from https://developer.garmin.com/connect-iq/sdk/
   - Accept the license, download for Mac
   - Run the SDK Manager, download the latest SDK and device definitions
   - Accept when prompted to set as active SDK

3. **VS Code Monkey C extension** (recommended)
   - Install "Monkey C" by Garmin from the VS Code Extensions Marketplace
   - After install, `Cmd+Shift+P` → `Monkey C: Verify Installation`

4. **Developer key** (required for signing builds)
   ```bash
   openssl genrsa -out developer_key 4096
   ```

## Setup

```bash
cp .envrc.example .envrc
# Edit .envrc — set GARMIN_SDK_HOME and DEVELOPER_KEY paths
source .envrc
```

If you use direnv, run `direnv allow` after creating `.envrc`.

## Build commands

| Command | Description |
|---------|-------------|
| `make build` | Compile debug version |
| `make simulator` | Start the Connect IQ simulator |
| `make run` | Build and load in simulator |
| `make release` | Compile release version (smaller) |
| `make clean` | Remove build artifacts |
| `make help` | Show all commands |

## Deploy to watch

1. `make release`
2. Connect your Fenix 7S via USB
3. Copy `OverPourApp.prg` to `GARMIN/Apps/` on the watch
4. Disconnect and find the app on the watch

## Project structure

```
├── source/                           # Monkey C source
│   ├── OverPourApp.mc                # App entry point
│   ├── OverPourView.mc               # Main view / UI
│   └── OverPourDelegate.mc           # Input handling
├── resources/                        # App resources
│   ├── drawables/                    # Icons and images
│   ├── layouts/                      # UI layouts
│   └── strings/                      # Text strings
├── manifest.xml                      # App configuration
├── monkey.jungle                     # Build configuration
└── Makefile                          # Build automation
```

## Development resources

- [Connect IQ Developer Guide](https://developer.garmin.com/connect-iq/)
- [Monkey C API Reference](https://developer.garmin.com/connect-iq/api-ref/)
- [Device Reference](https://developer.garmin.com/connect-iq/device-reference/)
