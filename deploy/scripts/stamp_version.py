#!/usr/bin/env python3
"""Stamp the preview version label onto:

  1. version.json           {"version": "X.Y.Z.NN"}
                            -> the in-app VersionLabel reads this at startup
                               (scenes/editor/UserSettings.gd::_sync_version_label);
                               exported in every build (*.json is in the include filter)
  2. export_presets.cfg     application/file_version + application/product_version
                            = "X.Y.Z.NN"  -> Windows exe properties
  3. (derived) artifact name LnzLive_PB-beta-vX.Y.Z-preview-NN.exe for the launcher to parse

Usage:
  stamp_version.py X.Y.Z NN [--presets PATH] [--check]

Examples:
  stamp_version.py 1.4.8 28
  stamp_version.py 1.4.9 3 --presets deploy/export_presets.cfg --check

--check verifies without writing

default preset path: export_presets.cfg at repo root (autobuild uses deploy/export_presets.cfg)
"""

import argparse
import json
import pathlib
import re
import sys

TAG_PREFIX = "PB-beta-v"
VERSION_FILE = "version.json"


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("version", help="base version, e.g. 1.4.8")
    parser.add_argument("preview", help="preview number, e.g. 01, 02, ..., 99 (leading zeros to 2 digits)")
    parser.add_argument(
        "--presets",
        default="export_presets.cfg",
        help="path to export_presets.cfg (default: repo-root copy)",
    )
    parser.add_argument(
        "--check", action="store_true", help="verify only; do not write"
    )
    args = parser.parse_args()

    if not re.fullmatch(r"\d+\.\d+\.\d+", args.version):
        sys.exit(f"stamp_version: version must look like X.Y.Z, got {args.version!r}")
    if not re.fullmatch(r"\d{2}", args.preview):
        sys.exit(f"stamp_version: preview number must be 2 digits, got {args.preview!r}")

    preview = int(args.preview)
    full = f"{args.version}.{preview}"
    root = pathlib.Path(__file__).resolve().parents[2]
    version_path = root / VERSION_FILE
    presets_path = pathlib.Path(args.presets)
    if not presets_path.is_absolute():
        presets_path = root / presets_path

    try:
        version_data = json.loads(version_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        sys.exit(f"stamp_version: cannot read {VERSION_FILE}: {exc}")
    version_data["version"] = full

    presets_text = presets_path.read_text(encoding="utf-8")
    for key in ("file_version", "product_version"):
        new_text, count = re.subn(
            rf"^application/{key}=.*$",
            f'application/{key}="{full}"',
            presets_text,
            count=1,
            flags=re.M,
        )
        if count != 1:
            sys.exit(
                f"stamp_version: could not find application/{key} "
                f"in {presets_path.name} to patch"
            )
        presets_text = new_text

    artifact = f"LnzLive_{TAG_PREFIX}{args.version}-preview-{preview:02d}.exe"

    errors = []
    if version_data.get("version") != full:
        errors.append(
            f"{VERSION_FILE} version is {version_data.get('version')!r}, expected {full}"
        )
    for key in ("file_version", "product_version"):
        match = re.search(rf'^application/{key}="([^"]+)"$', presets_text, re.M)
        if not match or match.group(1) != full:
            errors.append(
                f"{presets_path.name} {key} is "
                f"{match.group(1) if match else 'MISSING'}, expected {full}"
            )
    if "stable" in artifact.lower():
        errors.append("artifact name must never contain 'stable' (launcher would prefer it)")
    if errors:
        sys.exit("stamp_version: verification FAILED:\n  " + "\n  ".join(errors))

    if args.check:
        print(f"OK (check only): all touchpoints would be {full}")
        return

    version_path.write_text(json.dumps(version_data, indent=2) + "\n", encoding="utf-8")
    presets_path.write_text(presets_text, encoding="utf-8")
    print(f"Stamped {full} into {VERSION_FILE} and {presets_path.name}")
    print(f"Artifact name: {artifact}")


if __name__ == "__main__":
    main()