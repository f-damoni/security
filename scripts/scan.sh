#!/usr/bin/env bash
# Scan a folder with trivy: severity, exact line and fix.
# Usage: bash scripts/scan.sh azure/1-storage/bad
export MSYS_NO_PATHCONV=1
ROOT="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
docker run --rm -v trivy-cache:/root/.cache -v "$ROOT:/src" aquasec/trivy:latest config -q \
  --exit-code 1 --format template --template "@/src/scripts/table.tpl" "/src/$1" \
  && echo ">>> PASS: $1" || { echo ">>> FAIL: $1"; exit 1; }
