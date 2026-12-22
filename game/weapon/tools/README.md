# VX-4 asset tools

The carbine, APEX sight, gloves, watch, garment and effects are original procedural assets. The game loads the baked Godot resources in the parent folder and needs no Python runtime. There are no third-party model or texture downloads in this component.

To rebuild on Windows, use Python 3.13 with NumPy and Pillow and make the Godot 4.8 executable available as `godot` on PATH. The engraving atlas uses the installed Windows fonts Arial, Consolas and Segoe UI Symbol. No font files ship with the assets.

Run from the project root.

```powershell
python game/weapon/tools/carbine.py
python game/weapon/tools/gloves.py
godot --path game --headless --script res://weapon/tools/bake.gd
godot --path game --headless --script res://weapon/tools/verify.gd
godot --path game --rendering-method gl_compatibility --script res://weapon/tools/studio.gd
```

The two Python scripts use millimetres. The bake converts to metres and stores vertex normals, finish selection and colour, edge wear, local ambient occlusion and label coordinates in each ArrayMesh. The shader uses these with a shared texture containing grain, wear, scratches and weave. The automated test exercises six update rates from 20 to 144 Hz. Studio stills go in the ignored folder `game/weapon/.review/`.
