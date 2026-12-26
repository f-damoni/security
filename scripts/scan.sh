#!/usr/bin/env bash
# Scan a folder with checkov (free, runs in Docker).
# Usage: bash scripts/scan.sh azure/1-storage/bad
export MSYS_NO_PATHCONV=1
ROOT="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
docker run --rm -v "$ROOT:/src" bridgecrew/checkov:latest -d "/src/$1" --compact --quiet
