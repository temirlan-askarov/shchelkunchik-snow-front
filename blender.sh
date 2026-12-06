#!/bin/zsh
# Usage: ./blender.sh scripts/model.py  -> runs Blender headless with the script
exec /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python "$1" -- "${@:2}"
