# October30 Native

The [October30](https://github.com/lekevicius/october30) screen saver by Jonas Lekevicius — 371 Apple logos from the October 30, 2018 event — rebuilt so it runs on Apple Silicon and current macOS.

<p>
  <img src="screenshots/1.png" width="32%" alt="October30 Native showing a multicolour Apple logo">
  <img src="screenshots/2.png" width="32%" alt="October30 Native showing a pink Apple logo">
  <img src="screenshots/3.png" width="32%" alt="October30 Native showing a hand-drawn Apple logo">
</p>

The original is an Intel-only build from 2018 and shows a blank white screen on modern Macs. This repo keeps the original animation and artwork untouched and replaces only the native host.

## Install

1. Download `October30.Native.saver.zip` from [Releases](../../releases) and unzip it.
2. The build is not notarized, so clear the quarantine flag first:
   ```sh
   xattr -dr com.apple.quarantine "October30 Native.saver"
   ```
3. Double-click the `.saver` to install, then pick **October30 Native** in System Settings → Wallpaper → Screen Saver.

## Build from source

Needs Xcode Command Line Tools (`xcode-select --install`).

```sh
./build.sh --install
```

## What changed

- Native arm64 host (Objective-C, `WKWebView`) instead of the x86_64 Swift 4 binary.
- Page is served over a custom URL scheme; loaded from `file://`, WebGL rejects the images and transitions render black.
- WebKit window-occlusion detection is disabled; the legacy saver host always reports its window as occluded, which suspends the page.
- The host process exits when the saver is dismissed, since macOS 14+ otherwise leaves it animating in the background.

## Credits

Original screen saver, animation and assets © 2018 [Jonas Lekevicius](https://github.com/lekevicius/october30), MIT licensed. Apple logo artwork is © Apple Inc.
