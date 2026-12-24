#!/bin/zsh
set -eu
cd "${0:A:h}"
godot="${GODOT_BIN:-$HOME/Documents/games/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$godot" ]]; then
    print -u2 "Godot 4.8 not found at $godot. Set GODOT_BIN or open project.godot in Godot."
    exit 1
fi
if [[ ! -d .godot/imported ]]; then
    "$godot" --headless --path . --import
fi
exec "$godot" --path . "$@"
