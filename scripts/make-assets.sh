#!/usr/bin/env bash
# Makes the app icons, the in-app logo, the colours and the alert sounds. Xcode derives every size from the 1024 px icon.
# The source is a JPEG, which has no alpha channel, so these PNGs have none.
set -euo pipefail
cd "$(dirname "$0")/.."
INFO='"info":{"author":"xcode","version":1}'
icon() { # folder, platform
  mkdir -p "$1/AppIcon.appiconset"; echo "{$INFO}" > "$1/Contents.json"
  sips -s format png -z 1024 1024 Design/icon-source.jpg --out "$1/AppIcon.appiconset/AppIcon-1024.png" >/dev/null
  echo '{"images":[{"filename":"AppIcon-1024.png","idiom":"universal","platform":"'$2'","size":"1024x1024"}],'"$INFO}" > "$1/AppIcon.appiconset/Contents.json"
  sips -g pixelWidth -g pixelHeight -g hasAlpha "$1/AppIcon.appiconset/AppIcon-1024.png"
}
icon App/Assets.xcassets ios
icon Watch/Assets.xcassets watchos
A=Shared/Resources/Shared.xcassets; mkdir -p $A/Logo.imageset; echo "{$INFO}" > $A/Contents.json
for s in 2 3; do sips -s format png -z $((160*s)) $((160*s)) Design/icon-source.jpg --out $A/Logo.imageset/logo@${s}x.png >/dev/null; done
echo '{"images":[{"filename":"logo@2x.png","idiom":"universal","scale":"2x"},{"filename":"logo@3x.png","idiom":"universal","scale":"3x"}],'"$INFO}" > $A/Logo.imageset/Contents.json
color() { mkdir -p $A/$1.colorset; echo '{"colors":[{"idiom":"universal","color":{"color-space":"srgb","components":{"red":"'$2'","green":"'$3'","blue":"'$4'","alpha":"1.000"}}}],'"$INFO}" > $A/$1.colorset/Contents.json; }
color AccentColor 0x5E 0xC8 0xF8
color LaunchBackground 0x07 0x14 0x26
python3 tools/sounds.py
