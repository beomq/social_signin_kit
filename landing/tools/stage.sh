#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
target="${1:-_site}/landing"
mkdir -p "$target/preview"
cp landing/*.html landing/*.css landing/*.js landing/logo-catalog.json "$target/"
cp -R landing/locales landing/thumbs landing/brand "$target/"
node landing/tools/static-fallbacks.mjs "$target"
cp -R landing/preview/build/web/. "$target/preview/"
cp example/assets/fonts/OFL.txt "$target/preview/"
