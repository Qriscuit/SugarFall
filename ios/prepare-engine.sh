#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
    printf 'Usage: bash ios/prepare-engine.sh /path/to/ios.zip [/path/to/arm64-simulator.zip]\n' >&2
    exit 2
fi

ios_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
template_zip=$1
arm64_zip=${2:-}
template_sha256=1b4a5083d8124eb0885bfa7294676a0bac6a6c245141a0e7b279a61b464f10d0
arm64_sha256=89286814dae048d503e13bcc02aa0e30e9f336b5b0db8d2c87e88f11ec0fbf92
arm64_url=https://github.com/godot-mobile-plugins/godot-ios-builds/releases/download/4.6.3-stable/godot-ios-simulator-debug-4.6.3-stable.zip

verify_sha256() {
    local file=$1 expected=$2 actual
    actual=$(shasum -a 256 "$file")
    if [[ ${actual%% *} != "$expected" ]]; then
        printf 'Unexpected SHA-256 for %s. Expected %s.\n' "$file" "$expected" >&2
        return 1
    fi
}

verify_sha256 "$template_zip" "$template_sha256"

stage_dir=$(mktemp -d "$ios_dir/.engine.XXXXXX")
trap 'rm -rf "$stage_dir"' EXIT

if [[ -z "$arm64_zip" ]]; then
    arm64_zip="$stage_dir/arm64-simulator.zip"
    curl --fail --silent --show-error --location --retry 2 \
        --proto '=https' --proto-redir '=https' --output "$arm64_zip" "$arm64_url"
fi
verify_sha256 "$arm64_zip" "$arm64_sha256"

template_framework=libgodot.ios.debug.xcframework
project_framework=SugarFall.xcframework
device_slice=ios-arm64
simulator_slice=ios-arm64_x86_64-simulator

unzip -q "$template_zip" \
    "$template_framework/$device_slice/libgodot.a" \
    "$template_framework/$simulator_slice/libgodot.a" \
    'MoltenVK.xcframework/*' -d "$stage_dir"
unzip -p "$arm64_zip" godot-4.6.3-stable/bin/libgodot.ios.template_debug.arm64.simulator.a \
    > "$stage_dir/arm64-simulator.a"

device_lib="$stage_dir/$template_framework/$device_slice/libgodot.a"
intel_simulator_lib="$stage_dir/$template_framework/$simulator_slice/libgodot.a"
arm64_simulator_lib="$stage_dir/arm64-simulator.a"
universal_simulator_lib="$stage_dir/universal-simulator.a"

xcrun lipo -verify_arch arm64 "$device_lib"
xcrun lipo -verify_arch x86_64 "$intel_simulator_lib"
xcrun lipo -verify_arch arm64 "$arm64_simulator_lib"
xcrun lipo -create "$intel_simulator_lib" "$arm64_simulator_lib" -output "$universal_simulator_lib"
xcrun lipo -verify_arch arm64 "$universal_simulator_lib"
xcrun lipo -verify_arch x86_64 "$universal_simulator_lib"

mkdir -p "$ios_dir/$project_framework/$device_slice" "$ios_dir/$project_framework/$simulator_slice"
mv -f "$device_lib" "$ios_dir/$project_framework/$device_slice/libgodot.a"
mv -f "$universal_simulator_lib" "$ios_dir/$project_framework/$simulator_slice/libgodot.a"

for file in "$stage_dir"/MoltenVK.xcframework/Info.plist "$stage_dir"/MoltenVK.xcframework/*/libMoltenVK.a; do
    relative_path=${file#"$stage_dir/"}
    mkdir -p "$ios_dir/$(dirname "$relative_path")"
    mv -f "$file" "$ios_dir/$relative_path"
done

printf 'Prepared Godot 4.6.3 iOS and ARM64/Intel simulator libraries in %s.\n' "$ios_dir"
