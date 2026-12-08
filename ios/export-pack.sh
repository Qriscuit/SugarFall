#!/bin/bash
set -euo pipefail

if [[ $# -ne 1 || ! -x "$1" ]]; then
    printf 'Usage: %s /path/to/Godot.app/Contents/MacOS/Godot\n' "$0" >&2
    exit 2
fi

godot=$1
godot_version=$("$godot" --version)
case "$godot_version" in
    4.6.3.stable.*) ;;
    *) printf 'Use Godot 4.6.3 stable to match the iOS engine. Found %s.\n' "$godot_version" >&2; exit 2 ;;
esac
if [[ "$godot_version" == 4.6.3.stable.mono.* ]] && ! command -v dotnet >/dev/null &&
    [[ ! -x "${DOTNET_ROOT:-}/dotnet" && ! -x "${DOTNET_ROOT_ARM64:-}/dotnet" ]]; then
    printf 'Godot .NET needs the .NET SDK. Add dotnet to PATH or set DOTNET_ROOT.\n' >&2
    exit 2
fi

ios_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_dir=$(dirname -- "$ios_dir")
stage_dir=$(mktemp -d "${TMPDIR:-/tmp}/sugarfall-ios-pack.XXXXXX")
pending_pack=
cleanup() {
    rm -rf -- "$stage_dir"
    if [[ -n "$pending_pack" ]]; then
        rm -f -- "$pending_pack"
    fi
}
trap cleanup EXIT

# Include local edits and new game assets while honoring the repository's ignore rules.
git -C "$repo_dir" ls-files --cached --others --exclude-standard -z -- PLINKO > "$stage_dir/source-files"
while IFS= read -r -d '' source_file; do
    if [[ -f "$repo_dir/$source_file" ]]; then
        printf '%s\0' "$source_file"
    fi
done < "$stage_dir/source-files" > "$stage_dir/export-files"
rsync -a --from0 --files-from="$stage_dir/export-files" "$repo_dir/" "$stage_dir/"

project_dir="$stage_dir/PLINKO"
# The simulator wrapper does not include the optional native iOS AdMob plugin.
awk '
    /^\[admob\][[:space:]]*$/ {
        print
        print "general/ios/enabled=false"
        in_admob = 1
        found_admob = 1
        next
    }
    /^\[/ { in_admob = 0 }
    in_admob && /^general\/ios\/enabled[[:space:]]*=/ { next }
    { print }
    END { if (!found_admob) print "\n[admob]\n\ngeneral/ios/enabled=false" }
' "$project_dir/project.godot" > "$stage_dir/project.godot"
mv "$stage_dir/project.godot" "$project_dir/project.godot"

cat > "$project_dir/export_presets.cfg" <<'PRESET'
[preset.0]
name="iOS Simulator Pack"
platform="iOS"
runnable=false
export_filter="all_resources"
include_filter="data/*.json,data/*.txt,data/art/branding/studio_boot.png"
exclude_filter="data/preview_ads.json,data/production_ads.json,android/*,private/*,builds/*,tests/*,tools/*,docs/*,qa/*,verification/*,report/*,related_materials/*,.qa_data/*,concept-art/*,*.keystore,*.jks,*.p12,*.pfx,*.pem,*.key"
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]
application/bundle_identifier="org.example.sugarfall"
PRESET

"$godot" --headless --path "$project_dir" --import
pack="$stage_dir/SugarFall.pck"
"$godot" --headless --path "$project_dir" --export-pack 'iOS Simulator Pack' "$pack"
if [[ ! -s "$pack" || "$(head -c 4 "$pack")" != GDPC ]]; then
    printf 'Godot did not produce a valid PCK file.\n' >&2
    exit 1
fi

pending_pack=$(mktemp "$ios_dir/.SugarFall.pck.XXXXXX")
cp "$pack" "$pending_pack"
mv -f "$pending_pack" "$ios_dir/SugarFall.pck"
printf 'Exported %s\n' "$ios_dir/SugarFall.pck"
