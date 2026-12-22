# BREAKWATER playtest and art review

## What the tests cover

| Check | Result |
|---|---|
| [Mission](checks/mission_test.gd) | 37 checks passed. The bot deployed, took damage, died, restarted, paused, used the optic and fired at body and helmet targets. It cleared the pier, reloaded, jumped, walked to the terminal, interrupted and completed the download, handled the second squad, extracted and restarted. |
| [Grenades and fuel](checks/ordnance_test.gd) | 17 checks passed. They cover throwing, cooldown, inventory, bouncing, fuse timing, pause, explosions, cover, scoring, blast damage and redeployment. |
| [Weapon](game/weapon/tools/verify.gd) | 3,248 simulated frames and 180 shots across 20, 30, 60, 90, 120 and 144 Hz. Checks include optic alignment, muzzle position, reload completion and spent casings. |
| [Distribution](checks/distribution.py) | All nine hosted ZIP entries match the web export. The single HTML file contains the same WebAssembly and game pack after decoding. The test also checks for the embedded loader and license notices. |

The mission and ordnance tests run in headless Godot at fixed simulation speed. The bot can aim instantly. Its completion time and the weapon test rates do not measure browser performance. Run `python build.py` to repeat these checks and produce the browser releases. Use `python build.py --target all` to include Windows.

The desktop browser smoke tests used Microsoft Edge on Windows over loopback HTTP. They included loading, deployment, aiming, firing, pausing, grenade use and returning to the title. Opening a local file directly was blocked by the test browser's automation policy. The HTTP launcher is the verified route. Other devices, browsers and sustained frame rates have not been benchmarked.

## Windows

The Windows packaging test checks the PE machine type, the Godot pack directory, the shared scene, the native graphics resources and every byte of each ZIP entry. The Web test checks that the native scripts, lighting data and texture paths are absent from the browser pack.

The native ARM64 release was tested on a Qualcomm Adreno X2-85 with Direct3D 12, VSync enabled, a 1440 × 810 window and muted dummy audio. These are six-second combat samples from the extracted ZIP. Each sample includes 18 shots, panning and aiming. The benchmark restores the test player's health to keep the run going. The frame counts measure the engine's render loop. Display refresh and frame presentation can limit the number of visible frames.

| Setting | Mean FPS | Median frame | 95th percentile frame |
|---|---:|---:|---:|
| Performance | 132.1 | 6.95 ms | 7.98 ms |
| Balanced | 111.0 | 8.57 ms | 9.98 ms |
| High | 51.6 | 17.71 ms | 20.92 ms |
| Ultra | 34.4 | 28.62 ms | 31.83 ms |

First-run shader compilation, higher resolutions and longer play sessions may change the results. The x64 ZIP also completed all four passes under Windows on ARM emulation. Native Intel and AMD machines have not been measured. The Vulkan driver on this machine encountered queue submission errors during development. Direct3D 12 is the tested default. The OpenGL compatibility launch reached the title screen on ARM64.

To repeat the graphics review with a display, run the commands below from the project root. The first records the title, deployment, optic, firefight, cover, terminal and extraction views. The second measures a combat sequence without image readback or a fixed simulation rate. Replace `3` with `2`, `1` or `0` for High, Balanced or Performance.

```powershell
godot --path game --fixed-fps 60 --script ../checks/native_capture.gd '--' --quality=3 --label=ultra
godot --path game --script ../checks/native_capture.gd '--' --quality=3 --label=ultra --bench
```

Two independent AI reviewers compared anonymous Windows Ultra stills against the two published reference scenes described below. Both preferred the reference in the wide view and BREAKWATER in the cover view. The reviewers praised the worn rifle and lighting and identified the repeated shapes and straight edges of the pier as weaknesses. The second pass added chipped concrete, grates and brass. Still images do not test motion, animation quality or responsiveness.

## Original browser art comparisons

Six independent AI reviewers each received two pairs of unlabelled 960 × 540 stills, with left and right placement varied. They judged the images without project history or an answer key. BREAKWATER was captured in its engine with the HUD hidden. The references were published Modern Warfare 4 stills from [PS5 Pro coverage](https://www.inkl.com/news/a-weekend-with-cod-modern-warfare-4-on-ps5-pro-has-confirmed-most-of-my-suspicions-about-the-game) and [PC trailer coverage](https://www.gamequarter.be/nieuws/trailer-technische-updates-en-specs-gedropt-voor-pc-versie-van-call-of-duty-modern-warfare-4/). Reference images are excluded from the repository and the game.

Scores are subjective, out of ten. Each comparison used different scenes. The images have different lighting, camera angles and subject matter. These scores cannot establish equivalent graphics, animation, sound, input latency or gameplay quality.

| Round | BREAKWATER wide | Reference wide | BREAKWATER cover | Reference cover |
|---|---:|---:|---:|---:|
| 1 | 6.0 | 8.3 | 5.7 | 7.2 |
| 2 | 6.2 | 8.6 | 6.3 | 7.9 |
| 3 | 7.0 | 8.5 | 7.2 | 6.5 |
| 4 | 7.5 | 8.5 | 7.5 | 7.0 |
| 5 | 7.2 | 8.7 | 7.4 | 7.8 |
| 6 | 7.5 | 8.6 | 7.8 | 7.2 |

The wide reference won all six rounds. The final reviewer preferred BREAKWATER's close view for the running silhouette, worn concrete and rifle finish. They preferred the reference's wide view for its firelight, terrain, smoke and more visible figures.

The changes between rounds included ground shadows, varied stance and weight transfer, a guard sprinting to cover, a low firing position, wet asphalt, smoke, fire reflections, rifle wear and sleeve detail. A separate HUD review led to a dark crosshair outline, clearer compass spacing and improved contrast around guards. [Capture script](checks/capture.gd) and [comparison camera positions](checks/stills.gd) are included.

Remaining weaknesses include repeated wear on cover, hard edges, some dark silhouettes, limited indirect lighting and procedural poses that can look stiff. Fingers use fixed grip shapes and may clip during the reload. The release covers one single-player mission.
