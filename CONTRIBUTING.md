# Help bring back Zaphod’s

A small correction is a real contribution. [Share a memory](https://github.com/CraigThomasParsons/zaphods-revisited/issues/new?template=memory.md) or open an issue with the view number, what happened and what you expected. Tell us if you are estimating, and which year you remember. Never include private contact details.

* Artists can start with one object, such as a pedestal table or a drink shelf. Include a screenshot at eye height and the editable source for new work.
* Game developers can help with physical scale, lighting and how it feels to walk the route.
* Programmers can help with controls, accessibility, testing and packaging.

## Run the project

See [DEVELOPMENT.md](DEVELOPMENT.md) for full local setup, CLI commands, screenshot capture, and desktop build steps.

Quick start: install the standard [Godot 4.8 editor](https://godotengine.org/download/archive/4.8-stable/), import `game/project.godot`, and press **F5** (`main_v2.tscn` is the main scene). Leave `game/assets/york.glb` set to **Keep File** because `york.gd` loads it directly at runtime.

## Test a change

From the repository root, after importing, run the headless route check with Godot on your `PATH`:

```sh
godot --headless --path game --fixed-fps 60 --script res://check_v2.gd
```

Walk from the entrance to the stage and back. For a visual change, include a screenshot from one of the numbered views. Make a fork and submit a pull request for one change at a time. Only submit original work you can release under 0BSD or clearly document third-party rights before proposing an addition. Leave reference photos out of the game files.

## Make downloads

On Linux install matching standard Godot 4.8 export templates, Bash, `zip`, `unzip` and `sha256sum`. Run `tools/build.sh` from the repository root. The three archives and their checksums appear in `dist/`. Keep the credit files with each build.
