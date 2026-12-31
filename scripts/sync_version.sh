#!/usr/bin/env bash
# Keep the version number in one place.
#
# The version has to agree in three files: src/Build.gd (VERSION and CODE, which the game reads),
# project.godot (application/config/version) and export_presets.cfg (version/name and version/code,
# which the APK is stamped with). Three copies is how a release ends up stamped 2.2.7 while the game
# says 2.2.8, and it has already happened once.
#
# src/Build.gd is the source. This rewrites the other two from it.
#
#   scripts/sync_version.sh           write the derived files
#   scripts/sync_version.sh --check   exit 1 if the derived files disagree, write nothing
#
# Run it after anything that starts Godot: the engine rewrites project.godot and export_presets.cfg
# from the settings it loaded, so a hand edit made before a test run is gone by the time you commit.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CHECK=0
[[ "${1:-}" == "--check" ]] && CHECK=1

VERSION="$(sed -n 's/^const VERSION := "\([^"]*\)".*/\1/p' "$ROOT/src/Build.gd" | head -n1)"
CODE="$(sed -n 's/^const CODE := \([0-9]*\).*/\1/p' "$ROOT/src/Build.gd" | head -n1)"
[[ -n "$VERSION" && -n "$CODE" ]] || { echo "VERSION or CODE missing in src/Build.gd" >&2; exit 1; }

changed=0
check_file() {
	local path="$1"
	shift
	local before after
	before="$(cat "$path")"
	after="$(printf '%s' "$before" | "$@")"
	if [[ "$before" != "$after" ]]; then
		changed=1
		if [[ "$CHECK" -eq 0 ]]; then
			# Both sides came out of command substitution, so both have their trailing newlines
			# stripped: the comparison is fair, and the file gets one back on the way out.
			printf '%s\n' "$after" > "$path"
			echo "updated $(basename "$path") -> $VERSION ($CODE)"
		fi
	fi
}

check_file "$ROOT/project.godot" sed -e "s|^config/version=\".*\"$|config/version=\"$VERSION\"|"
check_file "$ROOT/export_presets.cfg" sed -e "s|^version/code=.*$|version/code=$CODE|" -e "s|^version/name=\".*\"$|version/name=\"$VERSION\"|"

if [[ "$CHECK" -eq 1 && "$changed" -eq 1 ]]; then
	echo "version drift: src/Build.gd says $VERSION ($CODE) but project.godot or export_presets.cfg disagree." >&2
	echo "run scripts/sync_version.sh and commit the result." >&2
	exit 1
fi
[[ "$CHECK" -eq 1 ]] && echo "version $VERSION ($CODE) agrees everywhere"
exit 0
