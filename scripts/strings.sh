#!/usr/bin/env bash
# Collects every text in the code into Shared/Resources/Localizable.xcstrings. Run it after scripts/build.sh.
# To add a language, add its translations in the catalogue, and el.lproj/theory.json and gear_catalog.json next to the English ones.
set -euo pipefail
source "$(dirname "$0")/env.sh"
F="$ROOT/Shared/Resources/Localizable.xcstrings"; ARGS=()
while IFS= read -r f; do ARGS+=(--stringsdata "$f"); done < <(find "$BUILD/DerivedData/Build/Intermediates.noindex/SKYatNight.build" -name "*.stringsdata" -path "*Debug*" -not -path "*Tests*")
xcrun xcstringstool sync "$F" "${ARGS[@]}"
python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["strings"]), "texts")' "$F"
