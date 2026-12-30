# Android and Windows test builds

These are development builds of The Endless Keep 0.8.0. The APK is signed with a development key. A differently signed build with the same application ID cannot update it in place. Uninstalling the game removes local checkpoints.

## Install and play

- **Android.** Open `The-Endless-Keep-Android-0.8.0.apk` on the device and follow the system prompts for installing from that source. With USB debugging already enabled, the alternative is `adb install -r The-Endless-Keep-Android-0.8.0.apk`. The APK uses `com.narmanb.endlesskeep`, supports ARM64 and ARMv7, and requires Android 7.0 or newer. Android 16 is the target SDK.
- **Windows.** Extract the ZIP and run `The-Endless-Keep.exe` with its matching `.pck` in the same directory. This export targets x86-64 Windows and uses Godot's Compatibility renderer. The development executable has no Windows signing certificate.

## Rebuild

Use Godot 4.7.2 with its matching standard export templates, a JDK and the Android SDK. This build used OpenJDK 21 and SDK platform and build tools 36. In Godot's Editor Settings, set **Export → Android → Java SDK Path** and **Android SDK Path**. Install Android platform tools, accept the SDK licenses and let Godot create or use a local debug keystore. The repo carries no signing key. On Linux with those tools installed, run:

```sh
./scripts/export.sh
```

The script imports assets, writes the signed debug APK and exports Windows to `build/windows`. Pass an output directory to override `build` or set `GODOT_BIN` to a specific Godot executable.

## Device checklist

| Device | Suggested first pass |
| --- | --- |
| Galaxy S25 Plus | Start at 180p with the display's default frame setting. Check the camera cutout in both landscape directions, simultaneous movement and look, hold-to-heavy, and whether the HUSH button remains reachable. Try 360p after the first run. |
| Retroid | Start at 180p. Compare the default frame setting with the 30 FPS cap. Check both sticks, triggers, bumpers, D-pad Up for draughts and D-pad Down for Silence. Try both touch and built-in controls. |
| Windows x86-64 | Launch from the extracted folder. Verify mouse capture and release, fullscreen and restore, controller hot-plug and Continue after process exit. |

On each device, save at Last Hearth, enter the Barracks, fight the Warden, visit the flooded nave and open the Passage vault. Change resolution and frame limit during play. Background the game while holding movement, resume, then close and relaunch to check Continue. Repeat a full route in airplane mode on Android. Listen for enemy warnings and check that the Silence accessibility option restores player sound cues. Record the device model, OS, settings, frame pacing in each room, any startup errors and whether controls or HUD cross the safe area.

The 30 FPS cap limits rendering. It does not change the fixed simulation rate or guarantee hitting the cap. The game still defaults to 180p and uses the display’s existing frame behavior until a limit is selected.

The Godot 4.7.2 non-Gradle exporter rewrote both Android provider authorities to the same package-specific authority. The APK passed signature, ZIP and alignment checks. During the first device install, check the package manager and launch logs for provider errors.
