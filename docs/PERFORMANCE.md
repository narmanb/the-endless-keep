# Phase 8 performance evidence

The baseline uses Godot 4.7.2, Compatibility OpenGL, Mesa llvmpipe with four worker threads, an X11 virtual display at 960 × 540, and dummy audio. Seed 314159 places the camera at the room entry and allows the game to spawn nearby creatures. It waits 0.65 seconds before sampling 1.5 seconds of rendered frame intervals. The measurements include wall-clock scheduling and software rasterization. GPU timings, sustained handheld performance and thermal behavior require hardware testing.

| Room | World height | Frames sampled | Median | 95th percentile | World draw calls |
| --- | ---: | ---: | ---: | ---: | ---: |
| Last Hearth | 180p | 15 | 96.85 ms | 174.42 ms | 120 |
| Watch Post | 180p | 41 | 30.92 ms | 70.36 ms | 53 |
| Flooded Nave | 180p | 33 | 42.23 ms | 68.77 ms | 32 |
| Redacted Stacks | 180p | 55 | 25.95 ms | 39.82 ms | 18 |
| Last Hearth | 540p | 18 | 88.06 ms | 102.49 ms | 105 |
| Watch Post | 540p | 19 | 86.32 ms | 108.98 ms | 53 |
| Flooded Nave | 540p | 27 | 58.37 ms | 79.58 ms | 32 |
| Redacted Stacks | 540p | 23 | 62.47 ms | 87.00 ms | 18 |

Godot reported 45.6 to 46.2 MiB of tracked static allocation in the sample. That metric excludes driver buffers. The baseline took 2.18 seconds to construct the title scene and 0.79 seconds to construct the expedition in the same process. The short windows and variable Last Hearth geometry counts make small differences unreliable. A shader trial gave mixed results across views, including higher median frame times in several 180p rooms. The shipped build keeps the Phase 7 shader.

Phase 8 renders a fresh world frame for the title or pause background, then leaves the world viewport disabled while the menu continues to draw. Changing the viewport size while paused requests another snapshot. The graphical regression checked the viewport update state before and after resuming. It also checked all touch targets at 125% UI scale in 960 × 540, 1080 × 486 and 800 × 600 windows, and injected application pause to verify cleared movement. Real mobile cutouts and OS suspend/resume still require a device. The frame cap can be switched live between display default, 60 and 30 FPS. Its preference survives a restart.

```sh
godot --path . --resolution 960x540 --script tests/profile.gd
godot --path . --resolution 960x540 --script tests/display.gd
godot --headless --path . --fixed-fps 60 tests/smoke.tscn -- --seed=314159
godot --headless --path . --fixed-fps 60 tests/combat.tscn -- --seed=314159
```

Use the physical-device checklist for extended sessions, actual device timings and audible mixing. [Platform QA](PLATFORM_QA.md)
