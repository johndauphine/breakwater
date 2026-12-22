# BREAKWATER playtest and art review

## What the tests cover

| Check | Result |
|---|---|
| [Mission](checks/mission_test.gd) | 37 checks passed. The bot deployed, took damage, died, restarted, paused, used the optic and fired at body and helmet targets. It cleared the pier, reloaded, jumped, walked to the terminal, interrupted and completed the download, handled the second squad, extracted and restarted. |
| [Grenades and fuel](checks/ordnance_test.gd) | 17 checks passed. They cover throwing, cooldown, inventory, bouncing, fuse timing, pause, explosions, cover, scoring, blast damage and redeployment. |
| [Weapon](game/weapon/tools/verify.gd) | 3,248 simulated frames and 180 shots across 20, 30, 60, 90, 120 and 144 Hz. Checks include optic alignment, muzzle position, reload completion and spent casings. |
| [Distribution](checks/distribution.py) | All nine hosted ZIP entries match the web export. The single HTML file contains the same WebAssembly and game pack after decoding. The test also checks for the embedded loader and license notices. |

The mission and ordnance tests run in headless Godot at fixed simulation speed. The bot can aim instantly. Its completion time and the weapon test rates do not measure browser performance. Run `python build.py` to repeat these checks and produce both releases.

The desktop browser smoke tests used Microsoft Edge on Windows over loopback HTTP. They included loading, deployment, aiming, firing, pausing, grenade use and returning to the title. Opening a local file directly was blocked by the test browser's automation policy. The HTTP launcher is the verified route. Other devices, browsers and sustained frame rates have not been benchmarked.

## Blind visual comparisons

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
