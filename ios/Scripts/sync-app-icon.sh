#!/usr/bin/env bash
set -euo pipefail

IOS_DIR=$(cd "$(dirname "$0")/.." && pwd)
ROOT_DIR=$(cd "$IOS_DIR/.." && pwd)
SOURCE_DIR="$ROOT_DIR/DesignAssets/AppIcon"
ASSET_DIR="$IOS_DIR/Cadeno/Resources/AppIcon.icon/Assets"

mkdir -p "$ASSET_DIR"
rm -f "$ASSET_DIR"/*.svg

cp "$SOURCE_DIR/bar-top.svg" "$ASSET_DIR/BarTop.svg"
cp "$SOURCE_DIR/bar-mid.svg" "$ASSET_DIR/BarMid.svg"
cp "$SOURCE_DIR/bar-bottom.svg" "$ASSET_DIR/BarBottom.svg"
cp "$SOURCE_DIR/time-cursor.svg" "$ASSET_DIR/TimeCursor.svg"

echo "Synced four 1024x1024 SVG layers into AppIcon.icon."
