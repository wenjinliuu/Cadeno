#!/usr/bin/env bash
set -euo pipefail

IOS_DIR=$(cd "$(dirname "$0")/.." && pwd)
ROOT_DIR=$(cd "$IOS_DIR/.." && pwd)
SOURCE_DIR="$ROOT_DIR/DesignAssets/AppIcon"
ASSET_DIR="$IOS_DIR/Cadeno/Resources/AppIcon.icon/Assets"

mkdir -p "$ASSET_DIR"
rm -f "$ASSET_DIR"/*.svg

cp "$SOURCE_DIR/outer-blue.svg" "$ASSET_DIR/OuterBlue.svg"
cp "$SOURCE_DIR/mid-green.svg" "$ASSET_DIR/MidGreen.svg"
cp "$SOURCE_DIR/mid-amber.svg" "$ASSET_DIR/MidAmber.svg"
cp "$SOURCE_DIR/inner-coral.svg" "$ASSET_DIR/InnerCoral.svg"
cp "$SOURCE_DIR/inner-violet.svg" "$ASSET_DIR/InnerViolet.svg"

echo "Synced five 1024x1024 SVG layers into AppIcon.icon."
