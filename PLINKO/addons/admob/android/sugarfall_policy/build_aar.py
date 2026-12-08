"""Rebuild the checked-in Godot Android ad policy bridge using pinned local dependencies."""

import argparse
import io
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
from zipfile import ZIP_STORED, ZipFile, ZipInfo


def archive(files):
    result = io.BytesIO()
    with ZipFile(result, "w", ZIP_STORED) as output:
        for name, content in sorted(files.items()):
            output.writestr(ZipInfo(name), content)
    return result.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--javac", default="javac")
    parser.add_argument("--android-jar", type=Path, required=True)
    parser.add_argument("--godot-aar", type=Path, required=True)
    parser.add_argument("--gma-aar", type=Path, required=True)
    parser.add_argument("--ump-aar", type=Path, required=True)
    parser.add_argument("--check", action="store_true", help="Check that the checked-in AAR is reproducible.")
    args = parser.parse_args()

    source = Path(__file__).resolve().parent
    output = source.parent / "bin" / "ads" / "libs" / "sugarfall-admob-policy.aar"
    with tempfile.TemporaryDirectory() as temp:
        scratch = Path(temp)
        android = scratch / "android.jar"
        shutil.copyfile(args.android_jar, android)
        jars = [android]
        for name, aar in (("godot", args.godot_aar), ("gma", args.gma_aar), ("ump", args.ump_aar)):
            jar = scratch / f"{name}.jar"
            with ZipFile(aar) as bundle:
                jar.write_bytes(bundle.read("classes.jar"))
            jars.append(jar)

        classes = scratch / "classes"
        subprocess.run([
            args.javac, "--release", "11", "-g:none", "-encoding", "UTF-8",
            "-classpath", os.pathsep.join(map(str, jars)), "-d", str(classes),
            str(source / "SugarfallAdMobPolicy.java"),
        ], check=True)
        aar = archive({
            "AndroidManifest.xml": (source / "AndroidManifest.xml").read_text(encoding="utf-8").encode("utf-8"),
            "classes.jar": archive({file.relative_to(classes).as_posix(): file.read_bytes()
                                    for file in classes.rglob("*.class")}),
            "proguard.txt": (source / "proguard.txt").read_text(encoding="utf-8").encode("utf-8"),
            "R.txt": b"",
        })
    if args.check:
        if output.read_bytes() != aar:
            parser.exit(1, f"{output.name} differs from the checked-in artifact\n")
        print(f"Verified {output.name}")
    else:
        output.write_bytes(aar)
        print(f"Built {output.name}")


if __name__ == "__main__":
    main()
