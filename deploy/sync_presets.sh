#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f export_presets.cfg ] || { echo "sync_presets: root export_presets.cfg not found" >&2; exit 1; }

grep -v '^custom_template/' export_presets.cfg > deploy/export_presets.cfg
echo "synced deploy/export_presets.cfg ($(grep -c '' deploy/export_presets.cfg) lines; custom_template paths stripped)"