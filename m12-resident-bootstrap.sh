#!/usr/bin/env bash
# =============================================================
# OikusNexus — m12-resident-bootstrap.sh
# Expo resident app (working scaffold)
# Run from oikusnexus/ root.
# =============================================================
set -euo pipefail

[ -d "apps/api" ] || { echo "Run from oikusnexus/ root"; exit 1; }

echo "→ M12: resident mobile scaffold"
mkdir -p apps/mobile-resident/src/screens

cat > apps/mobile-resident/package.json <<'EOF'
{
  "name": "@oikusnexus/mobile-resident",
  "version": "0.1.0",
  "private": true,
  "main": "node_modules/expo/AppEntry.js",
  "scripts": {
    "start": "expo start",
    "android": "expo start --android",
    "ios": "expo start --ios"
  },
  "dependencies": {
    "expo": "~51.0.0",
