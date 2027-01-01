# Homing

A 3D Godot prototype for an original adventure starring a corgi in Tideward, a
rainy dockside neighborhood. The desktop visual pass targets Godot 4.7's
Forward+ renderer at 1280 × 720.

Open `project.godot` in Godot 4.7 and press **F5**. Move with **WASD** or the
**arrow keys**, drag with the **right mouse button** to orbit, and press **E**
near the active marker. Sniff the scarf in Starter Yard, follow its scent through
the gate, then bark at the front door in Homecoming.

To insert a chapter, create a scene that inherits `campaign/chapter.tscn` and set
its chapter title. Add `Marker3D` children under `Objectives`, attach
`campaign/objective.gd` to each, and set their instructions. The order of these
children is the order of the objectives. Replace or customize the inherited
`Neighborhood` set for the new chapter. In `campaign/campaign.tscn`, insert the
scene in the Campaign node's **Chapters** array. Keep Homecoming last if it should
remain the finale. Chapters never reference each other.

The art uses a low perspective camera and a rust-and-cream corgi against
angular, blue-gray masonry. Cool shop lights lead to the service gate; copper
lamplight and plants distinguish the home. The meshes, materials, signs, and
weather are original project assets; see `art/asset-manifest.json` for the corgi's
photo references. The game imports `corgi/corgi_sculpt.glb` directly. To regenerate
it after editing the sculpt, run `python corgi/source/sculpt_corgi.py` with NumPy
and scikit-image installed, then reimport in Godot. The game itself does not need
Python.

Run the keyboard-driven campaign check from the project folder:

```powershell
godot_console --headless --path . --fixed-fps 60 --quit-after 2000 --script res://tests/campaign_test.gd
```
