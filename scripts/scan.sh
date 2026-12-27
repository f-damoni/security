#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Scan one folder for security problems with Trivy (free, runs in Docker):
#   - insecure settings in Terraform (misconfig)
#   - passwords, keys and tokens in any file (secret)
# Prints a table: severity | file:line | problem | fix.
#
# Usage (in Git Bash):
#   bash scripts/scan.sh azure/1-storage/bad    -> FAIL + table of findings
#   bash scripts/scan.sh azure/1-storage/good   -> PASS
# -----------------------------------------------------------------------------

# Stop Git Bash on Windows from rewriting paths like /src into C:/Program Files/...
export MSYS_NO_PATHCONV=1

# Repo root as a Windows path (C:/...), which Docker Desktop understands.
ROOT="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"

# Run Trivy in a container:
#   -v trivy-cache:...  keep Trivy's rule database between runs (faster)
#   -v "$ROOT:/src"     make the repo visible inside the container as /src
#   fs --scanners ...   scan files for insecure settings and for secrets
#   --skip-dirs         ignore Terraform's downloaded providers (.terraform)
#   --exit-code 1       return "failed" when something is found
#   --template          format the output with scripts/table.tpl
docker run --rm -v trivy-cache:/root/.cache -v "$ROOT:/src" aquasec/trivy:latest fs -q \
  --scanners misconfig,secret --skip-dirs "**/.terraform" \
  --exit-code 1 --format template --template "@/src/scripts/table.tpl" "/src/$1" \
  && echo ">>> PASS: $1" || { echo ">>> FAIL: $1"; exit 1; }
