# Help bring back Zaphod’s

A small correction is a real contribution. [Share a memory](https://github.com/CraigThomasParsons/zaphods-revisited/issues/new?template=memory.md) or open an issue with the view number, what happened and what you expected. Tell us if you are estimating, and which year you remember. Never include private contact details.

* Artists can start with one object, such as a pedestal table or a drink shelf. Include a screenshot at eye height and the editable source for new work.
* Game developers can help with physical scale, lighting and how it feels to walk the route.
* Programmers can help with controls, accessibility, testing and packaging.

## Run the project

1. Download the standard [Godot 4.8 editor](https://godotengine.org/download/archive/4.8-stable/) and a copy of this repository.
2. In Godot choose Import, select `game/project.godot` and open it.
3. Press F5. The main scene is `trial.tscn`. Layout A is the default. B is a historical comparison.

The interior starts in `game/maps` at 32 map units per metre. Look in `venue.gd` and `trial.gd` for geometry, `A.json` for extra furnishings, `walker.gd` for movement and `frontages.gd` and `shops.gd` for the street. Leave the GLB import mode on Keep File because the street loads it directly.

## Test a change

From the repository root, after importing, run these commands with Godot on your PATH.

```sh
godot --headless --path game --fixed-fps 60 --script res://smoke.gd
godot --headless --path game --fixed-fps 60 --script res://route.gd
godot --headless --path game --fixed-fps 60 --script res://route.gd -- --shared
```

Walk from the entrance to the stage and back. For a visual change, include a screenshot from one of the numbered views. Make a fork and submit a pull request for one change at a time. Only submit original work you can release under 0BSD or clearly document third-party rights before proposing an addition. Leave reference photos out of the game files.

## Make downloads

[Automated builds and releases](.github/RELEASES.md) explains how to get test downloads, review screenshots and publish a version.

On Linux install matching standard Godot 4.8 export templates, Bash, zip, unzip and sha256sum. Run `tools/build.sh` from the repository root. The three archives and their checksums appear in `dist/`. Keep the credit files with each build. See [itch.io setup](ITCH.md).
