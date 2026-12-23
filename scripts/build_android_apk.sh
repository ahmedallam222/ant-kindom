#!/usr/bin/env bash
# Export and verify the Ant Kingdom Android ARM64 APK.
# Usage: scripts/build_android_apk.sh [output.apk]
# Requires Godot 4.4.1 export templates. apksigner, zipalign, aapt2, and readelf
# checks run when those tools are on PATH. Store signing stays outside this helper.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
OUT="${1:-}"
if [[ -z "$OUT" ]]; then
	OUT="$(mktemp -d)/ant-kingdom-1.0.0.apk"
fi
mkdir -p "$(dirname "$OUT")"

if ! command -v "$GODOT" >/dev/null 2>&1 && [[ ! -x "$GODOT" ]]; then
	echo "Godot binary not found: $GODOT" >&2
	exit 1
fi

echo "== export debug Android -> $OUT"
"$GODOT" --headless --path "$ROOT" --export-debug Android "$OUT"
test -s "$OUT"

echo "== zip integrity"
unzip -tq "$OUT"

if command -v apksigner >/dev/null 2>&1; then
	echo "== apksigner"
	apksigner verify --verbose "$OUT"
else
	echo "SKIP apksigner (not installed)"
fi

if command -v zipalign >/dev/null 2>&1; then
	echo "== zipalign -P 16"
	zipalign -c -P 16 -v 4 "$OUT" || zipalign -c 4 "$OUT"
else
	echo "SKIP zipalign (not installed)"
fi

if command -v aapt2 >/dev/null 2>&1; then
	echo "== aapt2 badging"
	BADGING="$(aapt2 dump badging "$OUT")"
	printf '%s\n' "$BADGING"
	printf '%s\n' "$BADGING" | grep -q "package: name='org.antkingdom.living.previews5'"
	printf '%s\n' "$BADGING" | grep -q "versionCode='150'"
	printf '%s\n' "$BADGING" | grep -q "versionName='1.0.0'"
	printf '%s\n' "$BADGING" | grep -Eq "native-code: 'arm64-v8a'"
	if printf '%s\n' "$BADGING" | grep -q "uses-permission: name='android.permission.INTERNET'"; then
		echo "INTERNET permission must stay off" >&2
		exit 1
	fi
else
	echo "SKIP aapt2 (not installed)"
fi

echo "== package contents"
LIST="$(unzip -Z1 "$OUT")"
printf '%s\n' "$LIST" | grep -E '^lib/arm64-v8a/' >/dev/null
if printf '%s\n' "$LIST" | grep -Eq '^lib/(armeabi|x86)'; then
	echo "APK must be ARM64-only" >&2
	exit 1
fi
if printf '%s\n' "$LIST" | grep -Eq 'handoff/|tests/'; then
	echo "APK must exclude handoff and tests" >&2
	exit 1
fi

if command -v readelf >/dev/null 2>&1; then
	echo "== ELF alignment (16KB / 0x4000 when the NDK/templates provide it)"
	TMP="$(mktemp -d)"
	unzip -qo "$OUT" 'lib/arm64-v8a/*.so' -d "$TMP"
	shopt -s nullglob
	for so in "$TMP"/lib/arm64-v8a/*.so; do
		echo "-- $(basename "$so")"
		readelf -l "$so" | awk '/LOAD/ {print}'
		align="$(readelf -l "$so" | awk '/LOAD/ {print $NF; exit}')"
		echo "first LOAD align=$align"
		if [[ "$align" != "0x4000" ]]; then
			echo "NOTE: $(basename "$so") is not 16KB-aligned ($align). Godot 4.4.1 stock templates still ship 4KB ELF; rebuild with 16KB-ready templates before Play upload."
		fi
	done
	rm -rf "$TMP"
else
	echo "SKIP readelf (not installed)"
fi

echo "APK ready: $OUT"
ls -l "$OUT"
