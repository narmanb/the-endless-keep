# Android and Windows test builds

These are development builds of The Endless Keep 0.9.0-rc1. The APK is signed with a development key. A differently signed build with the same application ID cannot update it in place. Uninstalling the game removes local checkpoints.

## Install and play

- **Galaxy S25 Plus.** The smaller `The-Endless-Keep-ARM64-0.9.0-rc1.zip` contains only the 64-bit ARM build. Use this or the combined ARM build. Both install the same application.
- **Android ZIP.** In My Files or Files, go to Downloads, extract `The-Endless-Keep-Android-0.9.0-rc1.zip` and tap the APK inside. If a chat client reports “Couldn’t open file” with a workspace path, use the private browser download page from the build handoff. That error occurs before installation.
- **Android APK.** Open `The-Endless-Keep-Android-0.9.0-rc1.apk` on the device and follow the system prompts for installing from that source. With USB debugging already enabled, the alternative is `adb install -r The-Endless-Keep-Android-0.9.0-rc1.apk`. The APK uses `com.narmanb.endlesskeep`, supports ARM64 and ARMv7, and requires Android 7.0 or newer. Android 16 is the target SDK.
- **Windows.** Extract the ZIP and run `The-Endless-Keep.exe` with its matching `.pck` in the same directory. This export targets x86-64 Windows and uses Godot's Compatibility renderer. The development executable has no Windows signing certificate.

## Rebuild

Use Godot 4.7.2 with its matching standard export templates including `android_source.zip`, a full JDK with `javac`, and the Android SDK. The candidate uses Temurin 17, SDK platform 36 and Build Tools 36.1.0. Set `JAVA_HOME` and `ANDROID_HOME` and install the SDK command-line tools under `cmdline-tools/latest`. In Godot's Editor Settings, set **Export → Android → Java SDK Path** and **Android SDK Path**. Install Android platform tools, accept the SDK licenses and let Godot create or use a local debug keystore. The repo carries no signing key. On Linux with those tools installed, run:

```sh
./scripts/export.sh
./scripts/verify_apk.sh
```

The export script imports assets, installs the Gradle template if absent, writes the signed debug APK and exports Windows to `build/windows`. Pass an output directory to override `build` or set `GODOT_BIN` to a specific Godot executable.

To reproduce the compact phone build, use a scratch checkout of the same revision, set `architectures/armeabi-v7a=false` in the Android preset and keep `architectures/arm64-v8a=true`. Run the same export and verify with `./scripts/verify_apk.sh build/The-Endless-Keep.apk arm64`. Without the final argument, the verifier expects both architectures.

## Device checklist

| Device | Suggested first pass |
| --- | --- |
| Galaxy S25 Plus | Start at 180p with the display's default frame setting. Check the camera cutout in both landscape directions, simultaneous movement and look, hold-to-heavy, and whether the HUSH button remains reachable. Try 360p after the first run. |
| Retroid | Start at 180p. Compare the default frame setting with the 30 FPS cap. Check both sticks, triggers, bumpers, D-pad Up for draughts and D-pad Down for Silence. Try both touch and built-in controls. |
| Windows x86-64 | Launch from the extracted folder. Verify mouse capture and release, fullscreen and restore, controller hot-plug and Continue after process exit. |

On each device, save at Last Hearth, enter the Barracks, fight the Warden, visit the flooded nave and open the Passage vault. Change resolution and frame limit during play. Background the game while holding movement, resume, then close and relaunch to check Continue. Repeat a full route in airplane mode on Android. Listen for enemy warnings and check that the Silence accessibility option restores player sound cues. Record the device model, OS, settings, frame pacing in each room, any startup errors and whether controls or HUD cross the safe area.

The 30 FPS cap limits rendering. It does not change the fixed simulation rate or guarantee hitting the cap. The game still defaults to 180p and uses the display’s existing frame behavior until a limit is selected.

## Android packaging checks

Version 0.8.0 used the standard non-Gradle exporter. Both providers were assigned the same authority. Version 0.9.0-rc1 uses the Gradle source template and Android manifest merger. The first build needs network access to download the Gradle distribution and Android dependencies. The game runs offline. The generated `android/build` directory and signing keys stay out of Git.

The verifier checks signatures, alignment, package name, distinct FileProvider and AndroidX Startup authorities, launcher, absence of the internet permission, ZIP integrity, engine libraries and project assets. Pass an APK path to check another export. It requires Python 3 and the Android SDK. A successful check still needs a device install and launch test.

The template's Android Gradle Plugin 8.6.1 warns that its tested compile SDK goes up to 35. Godot targets 36. The merger also warns about optional metadata replacements and the build packages prebuilt native libraries without further symbol stripping.
