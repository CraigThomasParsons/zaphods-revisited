# Launch Zaphod's Revisited locally (default when you type `just`).
run *args:
    @"${GODOT_BIN:-godot}" --path "{{justfile_directory()}}/game" {{args}}

alias play := run

# Open the project in the Godot 4 editor.
editor:
    @"${GODOT_BIN:-godot}" --editor --path "{{justfile_directory()}}/game"

# Run headless walkability, basement washroom, Coat Check, and table-mover checks.
check:
    @"${GODOT_BIN:-godot}" --headless --path "{{justfile_directory()}}/game" --fixed-fps 60 --script res://check_v2.gd

alias test := check

# Render showcase screenshots into screenshots/ (pass pose keys to render a subset).
capture *args:
    @xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT_BIN:-godot}" --path "{{justfile_directory()}}/game" --rendering-driver opengl3 --script res://capture_v2.gd -- {{args}}

# Package Linux, Windows, and macOS release ZIPs + SHA256SUMS.txt into dist/.
build:
    @"{{justfile_directory()}}/tools/build.sh"
