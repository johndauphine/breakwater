# BREAKWATER

**[Play Breakwater in your browser](https://johndauphine.github.io/breakwater/)** · Desktop keyboard and mouse · No installation required

A single-player tactical FPS built for desktop browsers in Godot 4.8. The mission takes place on a fictional North Atlantic radar pier. You have one VX-4 carbine, two fragmentation grenades and a three-stage objective.

![High setting in-engine view, HUD hidden](Breakwater-preview.png)

## Play after cloning

The root [index.html](index.html) contains the complete game, including the engine, graphics and sound. It runs in a recent desktop browser with WebGL 2 and hardware acceleration. Playing requires no build, Godot installation, additional game downloads or Git LFS.

1. Clone the repository and open its folder. On Windows double-click **Play Breakwater.cmd**. On macOS or Linux with Python 3, run `python3 serve.py --open` in the repository root. The launcher opens [the local game](http://127.0.0.1:8732/index.html). Leave the console open until you finish.
2. To play without Python, open the root **index.html** directly in Edge or Chrome. Local file restrictions vary by browser. If startup stalls, use the launcher or any local HTTP server. The Windows launcher falls back to opening the HTML file when Python is unavailable.
3. Choose your graphics setting, difficulty and mouse speed. Click **Deploy**. Click once inside the view if the pointer has not been captured.
4. Clear five guards, then move up to the illuminated terminal at building 07. Hold **E** until the download finishes. Reinforcements enter from the pier. Reach the green smoke at the waterfront to extract. The second squad can be evaded.

The included server binds only to the local loopback interface. Run `python serve.py --port 8733 --open` to use a different port. The server exposes only the game files.

## Optional Windows edition

Download the [Windows x64 ZIP for Intel and AMD](https://github.com/johndauphine/breakwater/releases/latest/download/Breakwater-Windows-x64.zip) or the [Windows ARM64 ZIP for Snapdragon](https://github.com/johndauphine/breakwater/releases/latest/download/Breakwater-Windows-arm64.zip). **Extract the entire ZIP** and run **Breakwater.exe** with `Breakwater.pck` beside it. The game runs offline. The executables are unsigned, so Windows may show an unknown publisher warning.

For the highest fidelity, select **Ultra** under Graphics on the title or pause screen. Press **F11** or **Alt+Enter** to toggle fullscreen and **F3** to see your frame rate. If aiming feels sluggish, try High, then Balanced. If the normal launch fails, try `OpenGL Compatibility.cmd` in the extracted folder. Compatibility mode uses the lighter renderer and has three quality options.

Windows runs the same mission, controls, enemy AI and weapon code as the browser. Godot's Forward+ renderer adds 4K asphalt, 2K painted metal, reflective windows and extra pier detail. High and Ultra use temporal anti-aliasing, volumetric fog, screen-space indirect lighting and reflections. Ultra adds two-bounce VoxelGI and an 8192-pixel directional shadow atlas. Windows defaults to Direct3D 12 and stores preferences separately from the browser.

![Windows Ultra in-engine view of the pier with the HUD hidden](Breakwater-Windows.png)

## Controls

| Action | Input |
|---|---|
| Move and look | WASD and mouse. Arrow keys also turn the camera. |
| Fire or aim through optic | Hold left or right mouse button |
| Reload | R. An empty magazine also starts a reload. |
| Sprint | Hold Shift while moving forward |
| Crouch or slide | Hold C or Ctrl. Start during a sprint to slide. |
| Jump | Space |
| Throw a frag grenade | G |
| Use relay | Hold E at the terminal |
| Pause | P or Escape. Click Resume to recapture the mouse. |
| Show performance readout | F3 when the browser forwards this key |

Shots to the helmet are lethal. Red fuel drums explode once. Solid cover limits blast damage. Take cover for several seconds to regain health. Walk past fallen guards to recover ammunition once the reserve has room for a magazine. The relay restores health and ammunition reserves. Your own explosions hurt you but leave at least one health point.

In a browser choose **High** for the sharpest picture, **Balanced** for the default settings, or **Performance** to lower rendering cost. The game remembers options in the current browser profile. If the view is unresponsive, check that WebGL 2 and hardware acceleration are available. A keyboard and mouse are required for full control.

## Distribution

The [Pages workflow](.github/workflows/pages.yml) publishes the game automatically after a new release is pushed to `main`. It checks the embedded release, splits the engine and game assets into cacheable compressed downloads and adds a share preview. To preview the same site locally, run `python publish_pages.py` followed by `python -m http.server 8080 --bind 127.0.0.1 --directory _site`. Open [the preview](http://127.0.0.1:8080/).

To host the checked-in game, serve the root `index.html` alone on a static HTTP or HTTPS site. Its compressed assets are embedded in the page. It includes the credits and license notices.

Rebuilding also produces a multi-file release in `web/` and a `Breakwater-Web.zip` archive for hosting. Extract the ZIP with its index at the site root. Serve WebAssembly as `application/wasm` and the game pack as `application/octet-stream`. HTTP compression helps on slower connections. The game runs locally in the browser with no backend or third-party network calls.

## Development and checks

Open [game/project.godot](game/project.godot) with Godot 4.8. All game assets are local. To rebuild, install the matching official export templates in Godot and Python 3. Use the standard Godot executable on your path or supply its location with `--godot`. The web preset uses single-threaded WebAssembly and WebGL 2.

From the repository root, run

```powershell
python build.py
python serve.py --open
```

The build imports assets, runs the mission, grenade and rifle tests, exports the web build, packages it and checks the embedded data against the exported files. Use `python build.py --test-only` to run the engine checks without exporting. After changing the game, rebuild and commit the updated root `index.html` along with the source. Generated multi-file releases are ignored by Git. The server prefers the multi-file build when available. Use `python serve.py --portable --open` to test the single-file edition explicitly.

### Building Windows

Web stays the default target. Use `python build.py --target windows` for the two native executables and their ZIP files, or `python build.py --target all` to build and validate all three exports. The Windows presets use the official release templates for x86_64 and ARM64. The script places the runnable folders in `windows/x64` and `windows/arm64`. Windows graphics resources reside in `game/desktop` and are excluded from the Web export. The first texture import can take a few minutes.

The Ultra lighting data is checked in. After changing the static pier geometry, regenerate it on a GPU with `godot --path game --rendering-method forward_plus --script ../checks/bake_station.gd` and rebuild. To profile a Windows package, open PowerShell in its extracted folder and run `.\Breakwater.exe '--' --benchmark`. This cycles the supported graphics settings, fires and aims in a short encounter, writes frame times to `%APPDATA%\Godot\app_userdata\BREAKWATER\logs\godot.log` and exits. The benchmark leaves saved options intact.

This is a single original mission. Multiplayer, a campaign, touch controls and cross-device performance testing are outside this build. See [the playtest and visual assessment](CHECKS.md) for the verification scope and known limitations.

[Assets and attribution](web/Credits.txt) · [Godot and third-party licenses](web/Engine-licenses.txt) · [Godot license](https://godotengine.org/license/) · [Poly Haven CC0 terms](https://polyhaven.com/license)
