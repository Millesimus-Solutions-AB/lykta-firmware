#!/usr/bin/env bash
# Builds the gateway firmware on this computer: a Meshtastic release plus lykta-gateway.patch, for every board in
# boards.json. The result goes to dist/. GitHub does the same for releases (.github/workflows/release.yml).
#
#   ./build.sh                    Meshtastic's latest stable release
#   ./build.sh v2.7.26.54e0d8d    a specific release
#
# Stops if the patch doesn't fit the release. A clean build isn't proof that it works: test it on a gateway.
# Needs PlatformIO (pio) and downloads about 1 GB of tools to this folder the first time.
set -euo pipefail
cd "$(dirname "$0")"
HERE=$PWD
PIO=${PIO:-$(command -v pio || echo "$HOME/.platformio/penv/bin/pio")}
export PLATFORMIO_CORE_DIR=${PLATFORMIO_CORE_DIR:-$HERE/.platformio}

TAG=${1:-$(curl -fsSL https://api.github.com/repos/meshtastic/firmware/releases/latest | python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])')}
[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+\.[0-9a-f]+$ ]] || { echo "Not a Meshtastic release: '$TAG'" >&2; exit 1; }
SRC=$HERE/$TAG
[ -d "$SRC/.git" ] || git -c advice.detachedHead=false clone -q --depth 1 --recurse-submodules --shallow-submodules \
	--branch "$TAG" https://github.com/meshtastic/firmware.git "$SRC"
# This folder belongs to the script: start from the release every time.
git -C "$SRC" reset -q --hard && git -C "$SRC" clean -qfd
git -C "$SRC" apply "$HERE/lykta-gateway.patch" || { echo "The patch doesn't fit $TAG and needs updating." >&2; exit 1; }
VERSION=$(cd "$SRC" && python3 bin/buildinfo.py long)

for ENVNAME in $(python3 -c 'import json; print(*[b["env"] for b in json.load(open("boards.json"))])'); do
	echo "$ENVNAME…"
	rm -f "$SRC/.pio/build/$ENVNAME"/firmware-*.bin
	(cd "$SRC" && "$PIO" run -s -e "$ENVNAME")
done
python3 package.py "$SRC/.pio/build" "$VERSION" "$TAG"
