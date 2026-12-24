#!/usr/bin/env bash
# Export and verify the Ant Kingdom Android ARM64 APK.
# Usage: scripts/build_android_apk.sh [output.apk]
# Requires Godot 4.4.1 export templates. Gradle export is enabled so min/target
# SDK 24/36 apply. apksigner, zipalign, aapt2, and readelf checks run when those
# tools are on PATH. Store signing stays outside this helper.
# Set ALLOW_PREVIEW_4K=1 only for a local preview APK built with stock 4KB templates.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
OUT="${1:-}"
if [[ -z "$OUT" ]]; then
	OUT="$(mktemp -d)/ant-kingdom-arm64.apk"
fi
mkdir -p "$(dirname "$OUT")"

if ! command -v "$GODOT" >/dev/null 2>&1 && [[ ! -x "$GODOT" ]]; then
	echo "Godot binary not found: $GODOT" >&2
	exit 1
fi

# Expected version comes from the export preset so it can never drift.
VERSION_CODE="$(sed -n 's/^version\/code=\([0-9]*\).*/\1/p' "$ROOT/export_presets.cfg" | head -n1)"
VERSION_NAME="$(sed -n 's/^version\/name="\([^"]*\)".*/\1/p' "$ROOT/export_presets.cfg" | head -n1)"
[[ -n "$VERSION_CODE" && -n "$VERSION_NAME" ]] || { echo "version/code or version/name missing in export_presets.cfg" >&2; exit 1; }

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
	if ! zipalign -c -P 16 -v 4 "$OUT"; then
		echo "APK failed 16KB zip alignment" >&2
		exit 1
	fi
else
	echo "SKIP zipalign (not installed)"
fi

if command -v aapt2 >/dev/null 2>&1; then
	echo "== aapt2 badging"
	BADGING="$(aapt2 dump badging "$OUT")"
	printf '%s\n' "$BADGING"
	printf '%s\n' "$BADGING" | grep -Eq "^[[:space:]]*package: name='org\\.antkingdom\\.living\\.previews5'([[:space:]]|$)"
	printf '%s\n' "$BADGING" | grep -Fq "versionCode='${VERSION_CODE}'"
	printf '%s\n' "$BADGING" | grep -Fq "versionName='${VERSION_NAME}'"
	printf '%s\n' "$BADGING" | grep -Eq "sdkVersion:'24'([[:space:]]|$)"
	printf '%s\n' "$BADGING" | grep -Eq "targetSdkVersion:'36'([[:space:]]|$)"
	printf '%s\n' "$BADGING" | grep -Eq "^[[:space:]]*native-code: 'arm64-v8a'[[:space:]]*$"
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
	echo "== ELF alignment (16KB / 0x4000)"
	TMP="$(mktemp -d)"
	unzip -qo "$OUT" 'lib/arm64-v8a/*.so' -d "$TMP"
	shopt -s nullglob
	fail_align=0
	for so in "$TMP"/lib/arm64-v8a/*.so; do
		echo "-- $(basename "$so")"
		readelf -lW "$so" | awk '/LOAD/ {print}'
		while read -r align; do
			echo "LOAD align=$align"
			if [[ "$align" != "0x4000" ]]; then
				echo "$(basename "$so") LOAD alignment $align is not 0x4000" >&2
				fail_align=1
			fi
		done < <(readelf -lW "$so" | awk '/LOAD/ {print $NF}')
	done
	rm -rf "$TMP"
	if [[ "$fail_align" -ne 0 ]]; then
		if [[ "${ALLOW_PREVIEW_4K:-}" == "1" ]]; then
			echo "NOTE: 4KB ELF allowed only because ALLOW_PREVIEW_4K=1. Do not upload this APK to Play."
		else
			echo "Rebuild with 16KB-ready Godot templates before Play upload." >&2
			exit 1
		fi
	fi
else
	echo "SKIP readelf (not installed)"
fi

echo "APK ready: $OUT"
ls -l "$OUT"
