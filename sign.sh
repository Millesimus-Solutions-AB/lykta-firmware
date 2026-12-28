#!/usr/bin/env bash
# Signs the list of programs in dist/, so the Lykta app can tell that they come from us (Ed25519, manifest.json.sig).
# The list holds every program's checksum, so signing it covers them all.
#
#   ./sign.sh <private key>       sign dist/manifest.json
#   ./sign.sh --new <file>        make a new key, once. Put the public key it shows in signing-key.pub and in the
#                                 app (KEYS in src/lib/flash.ts), and the private one in the repository's secret.
set -euo pipefail
cd "$(dirname "$0")"
if [ "${1:-}" = --new ]; then
	[ -n "${2:-}" ] && [ ! -e "$2" ] || { echo "Give the name of a file that doesn't exist yet" >&2; exit 1; }
	(umask 077; openssl genpkey -algorithm ed25519 -out "$2")
	openssl pkey -in "$2" -pubout
	exit
fi
KEY=${1:?which private key}
openssl pkeyutl -sign -rawin -inkey "$KEY" -in dist/manifest.json -out dist/manifest.json.sig
# Checked against the public key, or a mistaken key would only be noticed when families can't install.
openssl pkeyutl -verify -rawin -pubin -inkey signing-key.pub -in dist/manifest.json -sigfile dist/manifest.json.sig
