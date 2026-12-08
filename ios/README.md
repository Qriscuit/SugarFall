# SugarFall on iOS

`main` is the source of truth for the shared Godot game in `PLINKO/`. The `iOS` branch adds the Xcode project and scripts in this directory. The pack script exports the `PLINKO/` files in the current checkout, and Xcode bundles the resulting pack.

## Build and run in the iPhone simulator

Use macOS with Xcode, an installed iOS simulator runtime, and Godot 4.6.3 .NET with the matching .NET export templates. Make the .NET 8 SDK available in your terminal. Install the templates in **Editor → Manage Export Templates** in Godot. [Godot downloads](https://github.com/godotengine/godot-builds/releases/tag/4.6.3-stable) · [Godot iOS export prerequisites](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_ios.html#requirements)

From the repository root, set these paths to your Godot executable and installed `ios.zip`.

```sh
godot_bin="/Applications/Godot_mono.app/Contents/MacOS/Godot"
ios_template="$HOME/Library/Application Support/Godot/export_templates/4.6.3.stable.mono/ios.zip"
bash ios/prepare-engine.sh "$ios_template"
bash ios/export-pack.sh "$godot_bin"
open ios/SugarFall.xcodeproj
```

On the existing SugarFall workstation, enable the local SDK with `source ../.tools/sugarfall/activate` first. The Godot executable and `ios.zip` are under `../.tools/godot/4.6.3-dotnet/` at `Godot_mono.app/Contents/MacOS/Godot` and `editor_data/export_templates/4.6.3.stable.mono/ios.zip` respectively.

`prepare-engine.sh` uses the official iOS template for the device and Intel simulator libraries. It verifies the SHA-256 of the Godot Mobile Plugins 4.6.3 ARM64 simulator archive before combining the two simulator architectures. You can pass the downloaded archive as the second argument to reuse it. Run this step when setting up a fresh checkout. [Godot Mobile Plugins release](https://github.com/godot-mobile-plugins/godot-ios-builds/releases/tag/4.6.3-stable)

Select the **SugarFall** scheme, choose an iPhone simulator, and press **⌘R**. For a clean rebuild, press **⇧⌘K** first. For a quick test, start the Bakery tutorial, play a tray, and check that collecting the result updates your coins. The simulator workflow requires no Apple team or provisioning profile. [Run on a simulator in Xcode](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)

Run `export-pack.sh` again whenever Godot scripts or assets change. The generated pack and engine libraries are local build inputs excluded from Git.

## Bring a `main` update into `iOS`

From a clean working tree, run the following after pushing shared game changes to `main`.

```sh
git fetch origin
git switch iOS
git merge --ff-only origin/iOS
git merge origin/main
```

If Git reports a merge conflict, resolve it and finish the merge before building. Run `bash ios/export-pack.sh "$godot_bin"`, build and test in Xcode, then push with `git push origin iOS`.

While on `iOS`, compare the branches after `git fetch origin`.

```sh
git log --oneline HEAD..origin/main   # main commits still to merge
git log --oneline origin/main..HEAD   # iOS commits absent from main
git diff --stat origin/main...HEAD    # files changed on iOS since the common base
```
