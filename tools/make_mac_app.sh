#!/bin/zsh
# Builds a standalone macOS app: Godot runtime + game.pck in Contents/Resources/Godot.pck (auto-loaded).
# usage: tools/make_mac_app.sh <work_dir> <dest_dir>
set -e
W=$1; D=$2; G=~/Downloads/Godot.app; ROOT=${0:A:h:h}
mkdir -p $W; rm -rf $W/Щелкунчик.app
$G/Contents/MacOS/Godot --headless --path $ROOT/godot_game --export-pack "Mac" $W/game.pck
ditto --norsrc --noextattr $G $W/Щелкунчик.app
cp $W/game.pck $W/Щелкунчик.app/Contents/Resources/Godot.pck
I=$W/icon.iconset; mkdir -p $I
for s in 16 32 128 256 512; do
  sips -z $s $s $ROOT/godot_game/build/web/index.apple-touch-icon.png --out $I/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) $ROOT/godot_game/build/web/index.apple-touch-icon.png --out $I/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $I -o $W/Щелкунчик.app/Contents/Resources/Game.icns
PL=$W/Щелкунчик.app/Contents/Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleIconFile Game.icns" -c "Set :CFBundleName Щелкунчик" -c "Set :CFBundleIdentifier com.mctim.shchelkunchik" $PL
/usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" $PL 2>/dev/null || true
xattr -cr $W/Щелкунчик.app; codesign --force --deep -s - $W/Щелкунчик.app
rm -rf $D/Щелкунчик.app; ditto $W/Щелкунчик.app $D/Щелкунчик.app
