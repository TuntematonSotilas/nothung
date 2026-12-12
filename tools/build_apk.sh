#!/usr/bin/env bash
# Builds the Android APK from the command line (docs/technical/10-build-and-release.md).
#
#   bash tools/build_apk.sh            # debug APK   -> build/nothung-debug.apk
#   bash tools/build_apk.sh --release  # release APK -> build/nothung-release.apk
#
# Godot: $GODOT_BIN (main executable, not _console.exe), else `godot` on the PATH, else a Godot
# executable in a Godot folder next to the repo.
# Release signing: the release keystore set in the editor (.godot/export_credentials.cfg, git-ignored)
# or the environment variables GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD.
# Passwords never go in export_presets.cfg.
set -euo pipefail

mode="debug"
for arg in "$@"; do
	case "$arg" in
		--release) mode="release" ;;
		--debug) mode="debug" ;;
		-h|--help)
			sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
			exit 0
			;;
		*)
			echo "Unknown option: $arg (use --release, --debug or --help)" >&2
			exit 2
			;;
	esac
done

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Godot: $GODOT_BIN, else godot / godot4 on the PATH, else a Godot executable (not _console) in a
# Godot folder next to the repo.
find_godot() {
	if [ -n "${GODOT_BIN:-}" ]; then echo "$GODOT_BIN"; return; fi
	local name
	for name in godot godot4; do
		if command -v "$name" >/dev/null 2>&1; then command -v "$name"; return; fi
	done
	local candidate
	for candidate in $(ls -1r "$(dirname "$root")/Godot"/Godot* 2>/dev/null); do
		case "$candidate" in *_console*|*.zip|*.txt) continue ;; esac
		if [ -f "$candidate" ] && [ -x "$candidate" ]; then echo "$candidate"; return; fi
	done
}
godot="$(find_godot)"
if [ -z "$godot" ] || ! command -v "$godot" >/dev/null 2>&1; then
	echo "Godot not found: set GODOT_BIN to the Godot 4.7.2 executable" >&2
	echo "(e.g. add 'export GODOT_BIN=/path/to/Godot_v4.7.2-stable_linux.x86_64' to ~/.bashrc)." >&2
	exit 1
fi
version="$("$godot" --version 2>/dev/null | tail -n 1 | tr -d '\r')"
echo "Godot: $godot ($version)"
case "$version" in
	4.7.2.*) ;;
	*) echo "Warning: the project is pinned to Godot 4.7.2 (docs/adr/0001-godot-gdscript-android.md)." >&2 ;;
esac

if [ "$mode" = "release" ] && [ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ] \
		&& ! grep -qs '^keystore/release="[^"]' "$root/game/.godot/export_credentials.cfg"; then
	echo "No release keystore: set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD," >&2
	echo "or set it in the editor (Project > Export > Android Debug > Keystore > Release)." >&2
	exit 1
fi

mkdir -p "$root/build"
output="$root/build/nothung-$mode.apk"
rm -f "$output"

echo "Importing the project..."
"$godot" --headless --path "$root/game" --import

echo "Exporting the $mode APK..."
# The "Android Debug" preset is the plain APK one; --export-release builds it with the release
# template and keystore ("Android Release" is the Gradle AAB for Google Play).
"$godot" --headless --path "$root/game" "--export-$mode" "Android Debug" "$output"

if [ ! -f "$output" ]; then
	echo "Export failed: $output was not created." >&2
	exit 1
fi
echo "Done: $output"
