<p align="center">
  <img src="assets/logo/play_store_512.png"
       alt="Mokapin App Logo"
       width="120" />
</p>

<h1 align="center">Mokapin App</h1>

<p align="center">
  Flutter mobile app for creating 3D device mockups with Mokapin.
</p>

## Overview

Mokapin App brings the Mokapin 3D device mockup editor to Android and iOS. It loads the web editor at `https://app.mokapin.com/` in a web view and connects it to device features such as the media picker and photo gallery.

## Features

- Create 3D device mockups with the Mokapin web editor.
- Select images or videos from the device for use in a mockup.
- Export mockup images to the device gallery on Android or through the share sheet on iOS.
- Display a branded launch screen until the editor is ready.
- Show an error screen with a retry action when the editor cannot be loaded.
- Match system bar icons to the editor's light or dark theme.

Video export is not supported on Android.

## Supported Platforms

| Platform | Status |
|---|---|
| Android | Debug build verified on an emulator. Requires Android 7.0 (API 24) or later. Release build not yet verified. |
| iOS | Debug build verified on an arm64 simulator. Requires iOS 15.0 or later. Release build not yet verified. |

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Application framework |
| Dart | Programming language |
| `webview_flutter` | Web editor display and JavaScript channels |
| `webview_flutter_android` | Android file selection from the web view |
| `image_picker` | Image and video selection on Android |
| `gal` | Saving exported images to the device gallery |
| `flutter_test` | Unit and widget testing |
| `flutter_lints` | Static analysis rules |

## Requirements

| Requirement | Description |
|---|---|
| Flutter SDK | `3.44.1`, the version used for development. The repository does not pin an SDK version. |
| Dart SDK | Bundled with Flutter. The package constraint is `^3.12.1`. |
| Git | Version control and repository access |
| Android SDK | Android development and builds |
| JDK | Version 17 or later for Android builds |
| macOS and Xcode | iOS development and builds |
| Internet connection | Required to load the editor |

## Getting Started

### Clone Repository

```bash
git clone git@github.com:anasmufida/mokapin-app.git
cd mokapin-app
```

### Install Flutter SDK

Install Flutter `3.44.1`, then verify the active version.

```bash
flutter --version
```

### Install Dependencies

```bash
flutter pub get
```

### Run Application

Start an emulator or simulator, or connect a device.

```bash
flutter devices
flutter run -d <device-id>
```

### Verify Application

Confirm that the launch screen shows the Mokapin logo and a progress bar, and that the editor opens when loading completes.

## Environment Configuration

The application has no build flavors, environment files, or Dart defines. The editor URL and the allowed domain are defined in `lib/core/site_config.dart`.

| Setting | Value | Description |
|---|---|---|
| `homeUrl` | `https://app.mokapin.com/` | Editor URL loaded at startup |
| `isAllowedUrl` | HTTPS on `mokapin.com` and its subdomains | Restricts main-frame navigation |

**Warning:** All builds, including debug builds, load the live Mokapin site.

## Project Structure

```text
lib/
├── app/
│   └── app.dart
├── core/
│   ├── brand_colors.dart
│   └── site_config.dart
├── features/
│   ├── editor/
│   ├── export/
│   └── upload/
└── main.dart
assets/
├── images/
└── logo/
test/
└── features/
```

| Location | Responsibility |
|---|---|
| `lib/app/` | Application widget and home page |
| `lib/core/` | Site configuration and brand colors shared across features |
| `lib/features/editor/` | Web view, launch screen, load errors, and system bar appearance |
| `lib/features/export/` | Export interception and gallery saving |
| `lib/features/upload/` | Media selection for the Android web view |
| `assets/images/` | Images bundled with the application |
| `assets/logo/` | Source logo files, not bundled with the application |
| `test/features/` | Tests organized by feature |

## Architecture & Conventions

The application uses a lightweight feature-first structure. Features are flat directories without separate data, domain, and presentation layers.

### Web View Integration

Scripts injected after the page loads send messages to Flutter through JavaScript channels.

| Channel | Purpose |
|---|---|
| `ExportChannel` | Receives exported files and export errors |
| `ThemeChannel` | Reports the active editor theme |
| `BootChannel` | Reports loading progress and editor readiness |

The launch screen depends on the `#boot` element of the web editor. If the element is missing, the launch screen closes when the page finishes loading.

### Development Conventions

- Organize functionality by feature under `lib/features/`.
- Keep dependencies one-way. `editor` may import `export` and `upload`, but not the reverse.
- Keep `core` independent of `app` and `features`.
- Import source files directly. Do not add files that only contain exports.
- Manage state with `setState` and pass dependencies through constructors.
- Return user messages from services and display them from the page.
- Write identifiers in English and user-facing text in Indonesian.

## Development Commands

### Static Analysis

```bash
flutter analyze
```

### Code Formatting

```bash
dart format lib test
```

### Check Changes

```bash
git diff --check
```

## Testing

The project contains unit and widget tests. Widget tests use a fake web view and do not require network access.

Run a focused test:

```bash
flutter test test/features/export/export_service_test.dart
```

Run the full test suite:

```bash
flutter test
```

All 13 tests passed on December 23, 2026.

## Build & Release

### Build Android

Build a debug APK. This command is verified.

```bash
flutter build apk --debug
```

Build a release APK or app bundle. These commands are not yet verified.

```bash
flutter build apk --release
flutter build appbundle --release
```

### Build iOS

Build for the simulator on an Apple Silicon Mac. This command was verified with Flutter `3.44.1` and Xcode 27.3.

```bash
FLUTTER_XCODE_ARCHS=arm64 flutter build ios --simulator --debug
```

Build a release archive. This command is not yet verified and requires a signing team.

```bash
flutter build ipa --release
```

### Build Output

| Build | Output |
|---|---|
| Android APK | `build/app/outputs/flutter-apk/` |
| Android app bundle | `build/app/outputs/bundle/release/` |
| iOS simulator | `build/ios/iphonesimulator/Runner.app` |
| iOS archive | `build/ios/archive/` and `build/ios/ipa/` |

### Release Signing

Android release builds are currently signed with the debug key. Configure a release key in `android/app/build.gradle.kts` before distribution.

The iOS project does not define a development team. Select one in Xcode under **Signing & Capabilities** before building for a device or distribution.

Keep signing credentials outside version control.

### Application Versioning

The version is defined in `pubspec.yaml` as `MAJOR.MINOR.PATCH+BUILD`. Increase the build number for each store upload.

## Branching Strategy

| Branch | Purpose |
|---|---|
| `main` | Default branch |
| `anas-working-branch` | Working branch, merged into `main` through pull requests |

## Troubleshooting

| Issue | Solution |
|---|---|
| Dependency resolution fails because of the SDK version | Run `flutter --version` and switch to Flutter `3.44.1`. |
| iOS simulator build exits with status code 255 | Prefix the build command with `FLUTTER_XCODE_ARCHS=arm64`. This affects Flutter `3.44.1` with Xcode 27.3. |
| The "Mokapin tidak bisa dimuat" screen appears | Check the internet connection and select **Coba lagi**. |
| An old icon or launch screen appears on iOS | Delete the application and install it again. |
| Android reports an unknown license status | Run `flutter doctor --android-licenses`. |
| iOS device build fails because of signing | Select a development team in Xcode. |
| Part of the mockup screen is black on the Android emulator | Test on a physical device. The cause has not been confirmed. |
