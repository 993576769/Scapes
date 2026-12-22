<p align="center"><a href="README.md">简体中文</a> · <strong>English</strong></p>

<p align="center">
  <img src="docs/images/scapes.svg" width="100%" alt="Scapes, a menu bar wallpaper app for Mac">
</p>

<p align="center">
  <strong>Pick an Unsplash photo from your menu bar or let Scapes change your wallpaper on a schedule.</strong>
</p>

<p align="center">macOS 14+ · Apple Silicon and Intel · SwiftUI + AppKit</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#appearance-and-rotation">Appearance and rotation</a> · <a href="#development-and-releases">Development and releases</a>
</p>

## Choose a wallpaper

Click the viewfinder icon in the menu bar to see a landscape photo. Release builds include the Unsplash access key. The app interface is in Simplified Chinese.

The preview matches the aspect ratio of the display it opens on. If the image fails to load, Scapes retries twice. Click **重新加载** (Reload) or reopen the panel to try the same photo again.

<p align="center">
  <img src="docs/images/preview.png" width="47%" alt="Lake Braies in the light panel">
  <img src="docs/images/preview-dark.png" width="47%" alt="Lake Braies in the dark panel">
  <br>
  <sub>Lago di Braies · <a href="https://unsplash.com/photos/brown-house-near-body-of-water-zAjdgNXsMeg">Luca Bravo / Unsplash</a></sub>
</p>

| Action | Control |
| --- | --- |
| Preview another photo without changing your desktop | Shuffle icon (换一张) |
| Save the photo to Downloads without changing your desktop | Down arrow (下载) |
| Apply the photo to your main display | **设为壁纸** |

## Install

### Homebrew

Install from the [Scapes tap](https://github.com/993576769/homebrew-tap). Homebrew selects the build for your processor.

```sh
brew install --cask 993576769/tap/scapes
```

### Manual download

1. Choose one ZIP from the [latest release](https://github.com/993576769/Scapes/releases/latest). Pick `arm64` for Apple Silicon, `x86_64` for Intel, or `universal` if unsure.
2. Unzip it, drag `Scapes.app` to Applications and open it.
3. Look for the viewfinder icon in the menu bar. Scapes has no Dock icon.

> The app is ad hoc signed and has not been notarized by Apple. macOS may block it on first launch.

## In-app updates

Starting with v0.1.3, choose **··· → 检查更新…** to review release notes and decide whether to install. Scapes checks daily unless you turn off **每日检查更新** in Settings. Sparkle verifies the signed feed and universal archive before installation, then relaunches Scapes.

Versions through v0.1.2 need a one-time manual upgrade. For Homebrew installations, prefer `brew update && brew upgrade --cask scapes` to keep the package manager’s records in sync.

## Appearance and rotation

Open **··· → 设置**. The appearance picker follows the system by default. Select **浅色** for light mode or **暗色** for dark mode.

Enter an interval in seconds and click **保存间隔并返回**. Use `1800` for half an hour, `3600` for an hour or `0` to turn rotation off (the default).

<p align="center">
  <img src="docs/images/settings-light.png" width="47%" alt="Settings in light mode">
  <img src="docs/images/settings.png" width="47%" alt="Settings in dark mode">
</p>

Rotation runs while Scapes is open. An interval of at least 30 minutes reduces API requests. Turn on **登录时启动** to launch Scapes when you log in.

<details>
<summary>Where are wallpapers stored?</summary>

Scapes keeps the ten most recent wallpapers and files in use by connected displays in `~/Library/Application Support/Scapes/Wallpapers`. It leaves photos in Downloads untouched.

</details>

## Development and releases

<details>
<summary><strong>Build from source</strong> · Swift 5.10 or later</summary>

Install Apple Command Line Tools. Create an untracked `.env` file in the project root with your [Unsplash Access Key](https://unsplash.com/developers).

```dotenv
UNSPLASH_ACCESS_KEY=your_access_key
```

Run `make run` to build and open the app. For Xcode, open [Package.swift](Package.swift) and set the same environment variable in the Run scheme. Test login items with the packaged app.

| Command | Result |
| --- | --- |
| `make check` | Run offline photo, file and rotation checks |
| `make app` | Build `.build/Scapes.app` for the host architecture |
| `make run` | Build and launch the app |
| `make zip` | Archive the host build |
| `make universal` | Build and verify an Intel and Apple Silicon archive |
| `make release` | Generate the universal ZIP and both single-architecture ZIPs |

</details>

<details>
<summary><strong>Publish a release</strong> · GitHub Actions</summary>

1. Set the repository Actions secret `UNSPLASH_ACCESS_KEY`. Builds fail without it. **The bundled value is readable by users. Never supply the Unsplash Secret Key.** Publish a new build after changing the access key.
2. Increment both `CFBundleShortVersionString` and `CFBundleVersion` in [Resources/Info.plist](Resources/Info.plist). Add bilingual notes to `ReleaseNotes/<version>.html`.
3. Push to the `release` branch. The [Release Scapes workflow](.github/workflows/release.yml) creates the matching tag and publishes a public release. You can also push a matching version tag or run the workflow manually.

The dedicated [Sparkle](https://sparkle-project.org/documentation/) signing key lives in the publisher’s macOS Keychain and the `SPARKLE_PRIVATE_KEY` Actions secret. Only the public key ships in `SUPublicEDKey`. Locally, run `make release` followed by `make appcast` to sign and verify with the `top.lazegull.scapes.sparkle` Keychain account. Back up the key securely. Independently distributed forks must replace the keys, bundle ID, feed and download URLs.

Attach the signed `appcast.xml` to every stable release. Clients fetch it from the latest release. The optional `HOMEBREW_TAP_TOKEN` needs Contents read/write access only to `993576769/homebrew-tap`. Without it, run `bash Scripts/update-tap.sh` locally with the exact published ZIPs after release.

The workflow needs write access to repository contents through `GITHUB_TOKEN`. It runs offline tests, builds both architectures, checks the signature and archive, then publishes release notes, all three ZIP files and their SHA-256 checksums. It skips existing releases for the same commit and stops if the tag points to another commit.

</details>
