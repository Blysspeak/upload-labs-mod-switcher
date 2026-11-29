#!/usr/bin/env bash
# Logic tests of the Mod Switcher mod, no game (spec mod-switcher.md R5.1): every tests/test_*.gd of the mod, methods test_*.
# godot runs from the mod dir, which has no project.godot, so res:// is the mod dir itself (same as tools/test-operator-logic.sh).
# Exit 0 only if the runner passed and the log has no SCRIPT ERROR, Parser Error or Parse Error: a runtime error inside a
# script does not change godot's exit code, so the log is searched.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MOD="$ROOT/mods/blysspeak-ModSwitcher"
cd "$MOD" || exit 2

log="$(mktemp)"
trap 'rm -f "$log"' EXIT
godot --headless --script res://tests/run_tests.gd 2>&1 | tee "$log"
rc=${PIPESTATUS[0]}

fail=0
if [ "$rc" -ne 0 ]; then
	echo "FAIL logic tests (godot exit $rc)"
	fail=1
fi
if grep -Eq 'SCRIPT ERROR|Parser Error|Parse Error' "$log"; then
	echo "FAIL script error in the log"
	fail=1
fi
echo "PASS lines: $(grep -c '^PASS ' "$log")"
if [ "$fail" -eq 0 ]; then echo "ALL GREEN"; else echo "RED"; fi
exit "$fail"
