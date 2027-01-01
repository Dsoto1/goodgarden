#!/usr/bin/env bash
# Ubuntu x86-64: bash tools/build_web.sh [--test-only]
# Set GODOT to an existing 4.3 executable with its Web templates to skip downloads.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if (( $# > 1 )) || [[ -n ${1:-} && $1 != --test-only ]]; then
  echo 'Usage: bash tools/build_web.sh [--test-only]' >&2
  exit 2
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
download() {
  local file=$1 sha512=$2
  curl -fsSL --retry 3 --connect-timeout 30 --output "$tmp/$file" \
    "https://github.com/godotengine/godot/releases/download/4.3-stable/$file"
  printf '%s  %s\n' "$sha512" "$tmp/$file" | sha512sum --check
}

# Keep the pinned editor and templates separate from the user's Godot installation.
godot=${GODOT:-}
if [[ -z "$godot" ]]; then
  export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
  editor=Godot_v4.3-stable_linux.x86_64
  download "$editor.zip" fd52bb4ba8acc30ca5accd1c566d470ad7282f891ccc0995dfafabcf92bcf76280ce182bf9d80ebd885f3ed2165d01e1fc3f2928436b15498dfbd98656c2a45a
  unzip -q "$tmp/$editor.zip" "$editor" -d "$tmp"
  godot="$tmp/$editor"
fi
version=$("$godot" --version)
[[ "$version" == 4.3.stable.* ]] || { echo "Expected Godot 4.3 stable, got $version" >&2; exit 1; }

"$godot" --headless --path . --import
"$godot" --headless --path . res://tools/validate_content.tscn
# In simulated time: a minute in the game takes as long as the computer needs for it.
"$godot" --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
if [[ ${1:-} == --test-only ]]; then exit 0; fi

if [[ -z ${GODOT:-} ]]; then
  templates=Godot_v4.3-stable_export_templates.tpz
  download "$templates" 476366caf0fd45a8f24136cf9cf1dc0bc2b96f7c82d53e5f82200b55aefd07b286d283fd6f1ce29e0de70648c5a51d3b12f96c6d4fafd4e8c4878ecda6406d6a
  template_dir="$XDG_DATA_HOME/godot/export_templates/4.3.stable"
  mkdir -p "$template_dir"
  unzip -qj "$tmp/$templates" templates/web_nothreads_release.zip templates/version.txt -d "$template_dir"
fi

# Export in a clean directory so an earlier build cannot mask missing files.
mkdir "$tmp/web"
"$godot" --headless --path . --export-release Web "$tmp/web/index.html"
for ext in html js pck wasm audio.worklet.js; do
  [[ -s "$tmp/web/index.$ext" ]] || { echo "Missing index.$ext" >&2; exit 1; }
done
"$godot" --headless --path . --script res://tools/web_sound.gd -- "$tmp/web/index.js"
if command -v node >/dev/null; then node tools/check_web_pencil.cjs "$tmp/web/index.js"; fi
grep -Fq 'const GODOT_THREADS_ENABLED = false;' "$tmp/web/index.html"
# The game's own page (html/shell.html), not Godot's default one.
grep -Fq 'window.goodGardenLoading' "$tmp/web/index.html"
grep -Fq 'src="index.png"' "$tmp/web/index.html"
# Godot expands the indexed splash to RGB on export. Preserve the original palette.
cp assets/boot_splash/boot_splash.png "$tmp/web/index.png"

notices="$tmp/web/licenses.txt"
"$godot" --headless --path . --script res://tools/web_notices.gd -- "$notices"
grep -q 'Godot Engine' "$notices"
{
  printf '\nEB Garamond\n\n'
  cat assets/third_party/fonts/eb_garamond/OFL.txt
  printf '\nAdditional game assets\n\nFood Mega Pack Pro\nBinbun Skies by Binbun\nBread oven made with Artlist\n'
  for notice in assets/third_party/{audio,kaykit,kenney,quaternius}/*/{[Ll]icense*,LICENSE,CREDITS}.txt; do
    if [[ -f "$notice" ]]; then
      printf '\n%s\n\n' "${notice#assets/third_party/}"
      cat "$notice"
    fi
  done
} >> "$notices"

mkdir -p build
if [[ -e build/web || -L build/web ]]; then mv build/web "$tmp/previous"; fi
mv "$tmp/web" build/web
echo "Tested single-threaded release available in build/web/"
