#!/bin/bash
set -eu
app=$1
codesign --verify --strict "$app"
req=$(codesign -dr - "$app" 2>&1 | sed -n 's/^\(# \)\{0,1\}designated => //p')
[[ "$req" == *'identifier "com.matr1x.livecaption"'* && "$req" == *'certificate leaf = H"'* ]] || { echo "Not certificate-pinned: $req" >&2; exit 1; }
codesign -v -R="$req" "$app"
if [[ $# -gt 1 ]]; then
 codesign --verify --strict -R="$req" "$2"
 other=$(codesign -dr - "$2" 2>&1 | sed -n 's/^\(# \)\{0,1\}designated => //p')
 [[ "$other" == "$req" ]]
fi
printf '%s\n' "$req"
