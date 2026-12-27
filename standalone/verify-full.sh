#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dmg="$HOME/Downloads/Matr1X-LiveCaption-2.0-Standalone-arm64-R5.dmg"
hdiutil verify -quiet "$dmg"
mnt=${1:-}
if [[ -z "$mnt" ]]; then
 mnt=$(mktemp -d "$HOME/.hermes/cache/scratch/M1X-mount.XXXXXX")
 diskutil image attach --readOnly --mountOptions nobrowse --mountPoint "$mnt" "$dmg"
 trap 'diskutil eject "$mnt"' EXIT
fi
app="$mnt/Matr1X LiveCaption.app"
[[ $(readlink "$mnt/Applications") == /Applications ]]
[[ -f "$mnt/说明.txt" && -f "$mnt/.DS_Store" ]]
../.pack/bin/python - "$mnt" <<'PY'
from ds_store import DSStore
import sys,pathlib
m=pathlib.Path(sys.argv[1]);print([p.name for p in m.iterdir()]);
with DSStore.open(str(m/'.DS_Store'),'r') as db:
 for key in ['Applications','Matr1X LiveCaption.app','说明.txt']:
  x=db[key]['Iloc'];print(key,x);assert x
 assert db['.']['icvp']['backgroundType']==2
PY
bash ../verify-signing.sh '/Applications/Matr1X LiveCaption.app' "$app"
codesign --verify --strict --deep "$app"
"$app/Contents/MacOS/LiveCaption" --check
python3 test.py "$app"
stat -f '%N %z bytes' "$dmg"
shasum -a 256 "$dmg"
