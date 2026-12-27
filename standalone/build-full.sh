#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app='out/Matr1X LiveCaption.app'
r="$app/Contents/Resources"
read -r id < ../signer.sha1
[[ $id =~ ^[A-F0-9]{40}$ ]]
../.pack/bin/python prepare.py
cp src/Info.plist "$app/Contents/"
cp src/Silero-LICENSE.txt src/ThirdParty.txt src/engine.py src/LiveCaption.icns "$r/"
swiftc -target arm64-apple-macosx26.0 -swift-version 5 src/*.swift -o "$app/Contents/MacOS/LiveCaption"
codesign -f -s "$id" --timestamp=none -r="designated => identifier \"com.matr1x.livecaption\" and certificate leaf = H\"$id\"" "$app"
bash ../verify-signing.sh "$app"
"$app/Contents/MacOS/LiveCaption" --check
codesign --verify --deep --strict "$app"
python3 test.py "$app"
