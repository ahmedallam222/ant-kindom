#!/usr/bin/env bash
# Export and verify the Ant Kingdom Android ARM64 APK.
# Usage: scripts/build_android_apk.sh [output.apk]
# Requires Godot 4.6.x export templates. The engine version is read from
# libgodot_android.so in the Android export template before export.
# Gradle export is enabled so min/target SDK 24/36 apply. apksigner, zipalign,
# and aapt2 checks run when those tools are on PATH. readelf is required after
# the APK is built. Store signing stays outside this helper.
# A local 4KB preview APK requires both ALLOW_PREVIEW_4K=1 and the second
# confirmation flag CONFIRM_PREVIEW_4K=1. ALLOW_PREVIEW_4K=1 alone is rejected.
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

if [[ "${ALLOW_PREVIEW_4K:-}" == "1" && "${CONFIRM_PREVIEW_4K:-}" != "1" ]]; then
	echo "ALLOW_PREVIEW_4K=1 requires the second confirmation flag CONFIRM_PREVIEW_4K=1." >&2
	echo "Re-run with ALLOW_PREVIEW_4K=1 CONFIRM_PREVIEW_4K=1 only for a local 4KB preview APK. Do not upload that APK to Play." >&2
	exit 1
fi

# The version is derived, not typed: src/Build.gd is the source and this rewrites the export preset
# and project.godot from it. Anything that started Godot may have rewritten them from what it loaded,
# so this runs immediately before the version is read.
bash "$ROOT/scripts/sync_version.sh"

# Expected version comes from the export preset so it can never drift.
VERSION_CODE="$(sed -n 's/^version\/code=\([0-9]*\).*/\1/p' "$ROOT/export_presets.cfg" | head -n1)"
VERSION_NAME="$(sed -n 's/^version\/name="\([^"]*\)".*/\1/p' "$ROOT/export_presets.cfg" | head -n1)"
[[ -n "$VERSION_CODE" && -n "$VERSION_NAME" ]] || { echo "version/code or version/name missing in export_presets.cfg" >&2; exit 1; }

resolve_template_path() {
	local raw="$1"
	if [[ -z "$raw" ]]; then
		return 1
	fi
	if [[ "$raw" == res://* ]]; then
		printf '%s\n' "$ROOT/${raw#res://}"
	elif [[ "$raw" == /* ]]; then
		printf '%s\n' "$raw"
	else
		printf '%s\n' "$ROOT/$raw"
	fi
}

template_version_dir() {
	local godot_ver template_id data_home candidate
	godot_ver="$("$GODOT" --version | head -n1 | tr -d '\r')"
	template_id="$(printf '%s\n' "$godot_ver" | sed -E 's/^([0-9]+\.[0-9]+(\.[0-9]+)?\.[^.]+).*/\1/')"
	[[ "$template_id" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?\.[^.]+$ ]] || {
		echo "Could not derive the export template folder from Godot version: $godot_ver" >&2
		return 1
	}
	# Match the directory Godot itself uses for this process.
	if [[ "$(uname -s)" == "Darwin" ]]; then
		candidate="$HOME/Library/Application Support/Godot/export_templates/$template_id"
	else
		candidate="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$template_id"
	fi
	if [[ -d "$candidate" ]]; then
		printf '%s\n' "$candidate"
		return 0
	fi
	echo "Android export templates not found for $template_id in $candidate" >&2
	return 1
}

extract_libgodot_android() {
	local archive="$1"
	local dest="$2"
	local entry=""
	if [[ -f "$archive" && "$archive" == *.so ]]; then
		cp "$archive" "$dest/libgodot_android.so"
		return 0
	fi
	[[ -f "$archive" ]] || { echo "Export template missing: $archive" >&2; return 1; }
	entry="$(unzip -Z1 "$archive" | grep -E '(^|/)libs/debug/arm64-v8a/libgodot_android\.so$' | head -n1 || true)"
	if [[ -z "$entry" ]]; then
		entry="$(unzip -Z1 "$archive" | grep -E '(^|/)arm64-v8a/libgodot_android\.so$' | head -n1 || true)"
	fi
	if [[ -z "$entry" ]]; then
		entry="$(unzip -Z1 "$archive" | grep -E '(^|/)libgodot_android\.so$' | head -n1 || true)"
	fi
	[[ -n "$entry" ]] || { echo "libgodot_android.so not found in $archive" >&2; return 1; }
	unzip -p "$archive" "$entry" > "$dest/libgodot_android.so"
	test -s "$dest/libgodot_android.so"
}

echo "== engine version from libgodot_android.so"
TEMPLATE_TMP="$(mktemp -d)"
CUSTOM_DEBUG="$(sed -n 's/^custom_template\/debug="\(.*\)"/\1/p' "$ROOT/export_presets.cfg" | head -n1)"
USE_GRADLE="$(sed -n 's/^gradle_build\/use_gradle_build=\(.*\)/\1/p' "$ROOT/export_presets.cfg" | head -n1)"
TEMPLATE_ARCHIVE=""
if [[ -n "$CUSTOM_DEBUG" ]]; then
	TEMPLATE_ARCHIVE="$(resolve_template_path "$CUSTOM_DEBUG")"
elif [[ -f "$ROOT/android/build/libs/debug/arm64-v8a/libgodot_android.so" ]]; then
	TEMPLATE_ARCHIVE="$ROOT/android/build/libs/debug/arm64-v8a/libgodot_android.so"
else
	TEMPLATE_DIR="$(template_version_dir)"
	if [[ "$USE_GRADLE" == "true" && -f "$TEMPLATE_DIR/android_source.zip" ]]; then
		TEMPLATE_ARCHIVE="$TEMPLATE_DIR/android_source.zip"
	elif [[ -f "$TEMPLATE_DIR/android_debug.apk" ]]; then
		TEMPLATE_ARCHIVE="$TEMPLATE_DIR/android_debug.apk"
	elif [[ -f "$TEMPLATE_DIR/android_source.zip" ]]; then
		TEMPLATE_ARCHIVE="$TEMPLATE_DIR/android_source.zip"
	else
		echo "No Android export template found in $TEMPLATE_DIR" >&2
		rm -rf "$TEMPLATE_TMP"
		exit 1
	fi
fi
extract_libgodot_android "$TEMPLATE_ARCHIVE" "$TEMPLATE_TMP"
ENGINE_LINE="$(grep -aaoE 'Godot Engine v[0-9]+\.[0-9]+(\.[0-9]+)?' "$TEMPLATE_TMP/libgodot_android.so" | head -n1 || true)"
ENGINE_VER="${ENGINE_LINE#Godot Engine v}"
echo "libgodot_android.so engine version: ${ENGINE_VER:-missing} ($TEMPLATE_ARCHIVE)"
rm -rf "$TEMPLATE_TMP"
if [[ ! "$ENGINE_VER" =~ ^4\.6(\.[0-9]+)?$ ]]; then
	echo "Aborting export: libgodot_android.so must report Godot 4.6.x, found '${ENGINE_VER:-missing}'." >&2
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

align_to_bytes() {
	local raw="$1"
	if [[ "$raw" == 0x* || "$raw" == 0X* ]]; then
		printf '%s\n' "$((raw))"
	elif [[ "$raw" =~ ^[0-9]+$ ]]; then
		printf '%s\n' "$raw"
	else
		printf '%s\n' 0
	fi
}

if ! command -v readelf >/dev/null 2>&1; then
	echo "readelf is required to verify ELF LOAD alignment" >&2
	exit 1
fi

echo "== ELF alignment (16KB / 0x4000)"
TMP="$(mktemp -d)"
mapfile -t SO_ENTRIES < <(printf '%s\n' "$LIST" | grep -E '\.so$' || true)
if [[ "${#SO_ENTRIES[@]}" -eq 0 ]]; then
	echo "APK contains no .so libraries" >&2
	rm -rf "$TMP"
	exit 1
fi
fail_align=0
for entry in "${SO_ENTRIES[@]}"; do
	unzip -qo "$OUT" "$entry" -d "$TMP"
	so="$TMP/$entry"
	echo "-- $entry"
	readelf -lW "$so" | awk '/LOAD/ {print}'
	load_count=0
	while read -r align; do
		load_count=$((load_count + 1))
		align_bytes="$(align_to_bytes "$align")"
		echo "LOAD align=$align ($align_bytes)"
		if [[ "$align_bytes" -lt 16384 ]]; then
			echo "$entry LOAD alignment $align is below 0x4000" >&2
			fail_align=1
		fi
	done < <(readelf -lW "$so" | awk '$1 == "LOAD" {print $NF}')
	if [[ "$load_count" -eq 0 ]]; then
		echo "$entry has no LOAD segments" >&2
		fail_align=1
	fi
done
rm -rf "$TMP"
if [[ "$fail_align" -ne 0 ]]; then
	if [[ "${ALLOW_PREVIEW_4K:-}" == "1" && "${CONFIRM_PREVIEW_4K:-}" == "1" ]]; then
		echo "NOTE: 4KB ELF allowed only because ALLOW_PREVIEW_4K=1 and CONFIRM_PREVIEW_4K=1. Do not upload this APK to Play."
	elif [[ "${ALLOW_PREVIEW_4K:-}" == "1" ]]; then
		echo "ALLOW_PREVIEW_4K=1 requires the second confirmation flag CONFIRM_PREVIEW_4K=1." >&2
		exit 1
	else
		echo "Rebuild with 16KB-ready Godot templates before Play upload." >&2
		exit 1
	fi
fi

echo "APK ready: $OUT"
ls -l "$OUT"
