#!/usr/bin/env bash
# Build dist/<mod-id>.zip for every mod in mods/ (or the ones named as arguments).
# Layout Mod Loader expects: mods-unpacked/<mod-id>/... at the zip root. The dev/ folder (test hook) and the tests/ folder are left out.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$ROOT/dist"
if [ "$#" -gt 0 ]; then ids=("$@"); else ids=($(cd "$ROOT/mods" && ls)); fi
for id in "${ids[@]}"; do
	stage="$(mktemp -d)"
	mkdir -p "$stage/mods-unpacked"
	cp -r "$ROOT/mods/$id" "$stage/mods-unpacked/$id"
	rm -rf "$stage/mods-unpacked/$id/dev" "$stage/mods-unpacked/$id/tests"
	rm -f "$ROOT/dist/$id.zip"
	(cd "$stage" && zip -qr "$ROOT/dist/$id.zip" mods-unpacked)
	rm -rf "$stage"
	echo "built dist/$id.zip"
	unzip -l "$ROOT/dist/$id.zip" | tail -n +4 | head -n -2
done
