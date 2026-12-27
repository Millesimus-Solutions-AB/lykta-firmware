#!/usr/bin/env python3
"""Collects the built programs in dist/ with the list the Lykta app reads.

    package.py <folder with firmware-*.bin> <version> <Meshtastic release>

Used by build.sh and by the GitHub workflow. Fails if a board is missing.
"""
import hashlib, json, pathlib, shutil, sys

here = pathlib.Path(__file__).resolve().parent
built, version, upstream = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
dist = here / "dist"
shutil.rmtree(dist, ignore_errors=True)
dist.mkdir()

images = []
for b in json.loads((here / "boards.json").read_text()):
    found = list(built.rglob(f"firmware-{b['env']}-{version}.bin"))
    if len(found) != 1:
        sys.exit(f"{b['name']}: expected one program, found {len(found)}")
    data = found[0].read_bytes()
    if data[:1] != b"\xe9":
        sys.exit(f"{b['name']}: not an ESP32 program")
    file = f"lykta-{b['env']}-{version}.bin"
    (dist / file).write_bytes(data)
    images.append({k: b[k] for k in ("hw", "chip", "name", "tested")}
                  | {"file": file, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()})

manifest = {"version": version, "upstream": upstream, "address": 0x10000, "images": images}
(dist / "manifest.json").write_text(json.dumps(manifest, indent="\t") + "\n")
# GPL-3.0: the source follows the program.
for f in ("lykta-gateway.patch", "build.sh", "package.py", "boards.json", "MESHTASTIC_VERSION", "LICENSE"):
    shutil.copy(here / f, dist)
print(f"{version}: {len(images)} boards")
