# Lantern Post

Cozy Android parcel-sorting game. Godot 4.3, portrait 1080x1920.

## Phase 1 (current): desk prototype

- Parcel on a wooden desk. Tap to shake (chime + haptic).
- Drag a wrapping paper from the tray onto the parcel.
- Hold the stamp to heat it, release on the parcel to seal (pop + haptic).
- Drag the sealed parcel into the matching cubby. Wrong cubby slides it back with a hint.
- Greybox shapes only. Procedural chime and paper sounds.

## Run

Open `project.godot` in Godot 4.3+ and press F5. Or from the command line:

```sh
godot --path lantern-post
```

## Test

Headless logic test:

```sh
godot --headless --path lantern-post -s res://tests/smoke_test.gd
```

## Layout

- `project.godot` — engine config (portrait, canvas_items stretch)
- `scenes/main.tscn` — root scene, script only
- `scripts/desk.gd` — desk logic, input, drawing, sound
- `tests/smoke_test.gd` — headless test
