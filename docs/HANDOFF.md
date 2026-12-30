# Phase 8 handoff

- Development branch `develop/endless-keep`
- Build source `6d2b290ae1312c1801ce31bea569ba11b108d59b`
- Next phase is **9 · Integrated polish and release candidate** on **Astra 6.3 High**.

## What landed

Godot export presets and `scripts/export.sh` produce a signed ARM64/ARMv7 Android test APK and an unsigned x86-64 Windows package. The Android build targets API 36 and supports API 24 and up. Build locally with Godot 4.7.2, its templates, JDK 21 and the Android SDK. [Build and installation guide](PLATFORM_QA.md)

Settings now offer 30 FPS and 60 FPS caps alongside the display default. The 180p default is preserved. Menus keep a rendered background snapshot so the world viewport can idle until play resumes. Resizing while paused refreshes the snapshot. The experimental shader change had mixed results under llvmpipe and was dropped. [Baseline and repro commands](PERFORMANCE.md)

## Verification and remaining work

- Linux tests covered 516 seeds, 11 atmosphere and puzzle checks, 155 navigation and input checks, and 90 combat checks.
- The graphical test verified three simulated window shapes at 125% interface scale, the pause snapshot, resume and input reset. Profiling ran on a Linux virtual display with Mesa software rasterization.
- APK validation checked the development signature, ZIP integrity, 16 KiB alignment, application ID, SDK levels, ABIs and packaged project data. Windows validation checked the x86-64 executable format and started the exported game pack with the matching Linux Godot engine.
- Galaxy S25 Plus, Retroid, Windows runtime, audible mixing, and extended-session GPU and thermal performance require physical testing.

## Start Phase 9

Review a complete seeded expedition in play. Focus on navigation clarity, creature tells, and pacing across the sanctuary, Barracks and optional branches. Follow the device checklist and repeat the export and regression checks after fixes. Package a versioned candidate build and record what was verified. [Master plan](MASTER_PLAN.md)
