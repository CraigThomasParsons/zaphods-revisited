# Developer Setup

This guide covers cloning **Zaphod’s Revisited**, running it in Godot 4, running automated walkability checks, capturing review screenshots, and building desktop release archives locally.

---

## Prerequisites

- **Git**
- **Godot 4.8 (Standard / GDScript edition)** — download from the [Godot 4.8 archive](https://godotengine.org/download/archive/4.8-stable/) or install via your OS package manager. The project uses the **GL Compatibility (`opengl3`)** renderer so it runs cleanly on integrated GPUs and headless Mesa `llvmpipe`.
- **Optional (headless Linux screenshots):** `xvfb-run`
- **Optional (packaging desktop ZIPs on Linux):** matching Godot 4.8 export templates, `bash`, `zip`, `unzip`, and `sha256sum`

---

## 1. Clone the repository

```sh
git clone https://github.com/CraigThomasParsons/zaphods-revisited.git
cd zaphods-revisited
```

If you plan to open a pull request, fork the repository on GitHub first and clone your fork.

---

## 2. Open and run in the Godot editor

1. Launch **Godot 4.8**.
2. Click **Import**, browse to `game/project.godot`, and click **Import & Edit**.
3. Wait for the initial asset import to finish.
   - **Important:** leave `game/assets/york.glb` set to **Keep File** in Godot's Import dock — `york.gd` loads it directly at runtime via `GLTFDocument`.
4. Press **F5** (or click the Play icon) to launch the main scene (`game/main_v2.tscn`).

---

## 3. Run from the command line

If `godot` is on your `PATH`, you can import assets and launch the project without opening the editor:

```sh
# One-time headless import (generates game/.godot/ cache)
godot --headless --path game --import

# Launch the walkthrough interactively
godot --path game
```

---

## 4. Project layout

```text
zaphods-revisited/
├── game/
│   ├── project.godot                   # Godot 4 project config (1280×720, GL Compatibility)
│   ├── main_v2.tscn                    # Main scene (loads venue_v2.gd)
│   ├── venue_v2.gd                     # Procedural interior + facade + lighting scene builder
│   ├── walker.gd                       # First-person CharacterBody3D controller (WASD + Shift sprint)
│   ├── table_mover.gd                  # Interactive table movement (persists to user://table_layout.json)
│   ├── floor_plan_v2.gd                # Live F2 2D floor plan overlay
│   ├── camera_poses_v2.gd              # Saved 1–9 / 0 review camera views
│   ├── york.gd, frontages.gd, shops.gd # York Street exterior and neighbouring storefronts (F3–F7)
│   ├── maps/zaphods_27_york_starter.map# 27 York storefront blockout (Valve 220 .map, 32 units = 1 m)
│   ├── assets/                         # Original procedural textures + york.glb street mesh
│   ├── check_v2.gd                     # Headless physics & route verification script
│   └── capture_v2.gd                   # Automated review screenshot exporter
├── tools/
│   ├── build.sh                        # Builds Linux, Windows, and macOS ZIPs + SHA256SUMS.txt
│   └── notices.gd                      # Generates GODOT.txt engine license notice
├── screenshots/                        # Showcase screenshots referenced by README.md
└── CONTRIBUTING.md                     # Contribution rules, asset licensing, and PR expectations
```

Legacy `game/trial.tscn` and `game/main.tscn` remain in the repo for reference while `game/main_v2.tscn` is the default entry point.

---

## 5. Run automated checks

Run the headless walkability and table-mover verification suite from the repository root:

```sh
godot --headless --path game --fixed-fps 60 --script res://check_v2.gd
```

Wait for `0` exit status and zero script errors. When making geometry or collision edits, also walk the affected route interactively from the York Street sidewalk to the stage and back.

---

## 6. Capture review screenshots

To regenerate the showcase screenshots in `screenshots/` using the Compatibility renderer:

```sh
godot --path game --rendering-driver opengl3 --script res://capture_v2.gd
```

On a headless Linux machine or terminal without a live display server, wrap the command with `xvfb-run`:

```sh
xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --rendering-driver opengl3 --script res://capture_v2.gd
```

---

## 7. Build desktop release archives (Linux)

1. Install the **Godot 4.8 Standard Export Templates** (via the Godot editor: *Editor → Manage Export Templates*, or into `~/.local/share/godot/export_templates/4.8.stable/`).
2. From the repository root, run:

```sh
./tools/build.sh
```

The script runs `--import`, verifies `check_v2.gd`, bundles `LICENSE`, `NOTICES.md`, `GODOT.txt`, and `START.txt` alongside each binary, and writes `Zaphods-Linux.zip`, `Zaphods-Windows.zip`, `Zaphods-macOS.zip`, and `SHA256SUMS.txt` into `dist/`.

---

## 8. Submitting changes

1. Create a feature branch for one focused change (`git checkout -b fix/bar-stair-handrail`).
2. Keep third-party reference photos and copyrighted assets out of the repository — commit only original work compatible with [Zero-Clause BSD](LICENSE) (or document third-party licenses in [NOTICES.md](NOTICES.md)).
3. Run `check_v2.gd` and attach eye-height screenshots for any visual or layout change.
4. Push your branch and open a pull request on GitHub. See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution guidelines.
