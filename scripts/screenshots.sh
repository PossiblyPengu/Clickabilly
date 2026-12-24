#!/bin/bash
# Photographs every skin in the Simulator. Usage: scripts/screenshots.sh OUTPUT_FOLDER [PART PARTS]
# Set SKINS to a list such as "pearl sorbet/green" to photograph only those.
# Set SHOTS to a list such as "home playing covers" to photograph only those states.
# Add a surface after an @, as in "pearl@oak".
# PART (from 0) of PARTS splits the skins between several machines.
set -euo pipefail
out="$1"; part="${2:-0}"; parts="${3:-1}"; mkdir -p "$out"
build=$(mktemp -d)
xcodebuild build -quiet -project RetroPlayer.xcodeproj -target RetroPlayer -configuration Debug \
  -sdk iphonesimulator ARCHS="$(uname -m)" SYMROOT="$build" CODE_SIGNING_ALLOWED=NO
phone=$(xcrun simctl list devices available | grep -E '^ +iPhone' | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl bootstatus "$phone" -b >/dev/null
xcrun simctl install "$phone" "$build/Debug-iphonesimulator/RetroPlayer.app"
for skin in $( (echo "${SKINS:-}" | tr -s ' ' '\n' | grep . || grep -oE 'Skin\(id: "[a-z]+"' RetroPlayer/Core/Skin.swift | cut -d'"' -f2) | awk "NR % $parts == $part"); do
  for shot in ${SHOTS:-home list playing covers clock settings hold dim timer full}; do
    case $shot in
      full) screen=playing; full=YES ;;
      home|list|playing|covers|clock|settings|hold|dim|timer|styles|volume|scrub|colours|fast|surfaces) screen=$shot; full=NO ;;
      *) echo "Unknown shot: $shot" >&2; exit 2 ;;
    esac
    surface=""; case $skin in *@*) surface="-surface ${skin#*@}";; esac
    xcrun simctl launch --terminate-running-process "$phone" com.example.RetroPlayer \
      -skin "${skin%@*}" $surface -screenshot "$screen" -fullScreen $full >/dev/null
    sleep 2
    xcrun simctl io "$phone" screenshot "$out/${skin/\//_}-$shot.png" >/dev/null 2>&1
  done
done
sips --resampleWidth 500 "$out"/*.png >/dev/null
