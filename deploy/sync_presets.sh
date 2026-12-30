#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f export_presets.cfg ] || { echo "sync_presets: root export_presets.cfg not found" >&2; exit 1; }

# custom_template/* : machine-specific paths (C:\Users\...) from the local editor are stripped
# modify_resources  : true makes Windows export require rcedit (Windows ONLY so will not work for GitHub Actions); keep false!
grep -v '^custom_template/' export_presets.cfg \
  | sed 's|^application/modify_resources=true|application/modify_resources=false|' \
  > deploy/export_presets.cfg
echo "synced deploy/export_presets.cfg ($(grep -c '' deploy/export_presets.cfg) lines; custom_template stripped, modify_resources=false)"