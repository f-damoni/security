# CLAUDE.md

Learning kit for security scanning of Azure Terraform in CI/CD. The owner is a DevOps engineer.

## How to work here
- Go step by step, one small example at a time. Finish and explain a step before starting the next one.
- Keep it minimal: as few files as possible, and delete anything that isn't needed.
- Use free tools only. Low Azure cost matters a lot.
- Don't add AKS until the owner asks for it.

## Layout
- `azure/<n>-<topic>/bad/main.tf` is intentionally insecure and must fail the scan.
- `azure/<n>-<topic>/good/main.tf` is the fixed version and must pass.
- `scripts/scan.sh <folder>` runs Trivy in Docker; `scripts/table.tpl` formats findings as severity / line / problem / fix.
- `.github/workflows/security.yml` is the CI scan of `azure/` with Trivy: `gate` (bad skipped, must pass) and `demo-bad`; results go to the run Summary and the Security tab (SARIF).

## Rules
- Never run `terraform apply` or deploy anything to Azure. This kit only scans code.
- Scanner is Trivy only (no checkov). A finding that isn't fixed gets `#trivy:ignore:<ID>` directly above the resource, with the reason in a comment line above the ignores. Say `COST dev` when it is ignored to save money.
- In `good` examples, use the cheapest secure option: Standard/LRS, Free tiers, small SKUs, tags `env` and `cost-center`.
- After changing an example, run `bash scripts/scan.sh` on both `bad` and `good`: bad must FAIL, good must PASS.
- On Windows Git Bash, Docker volume paths need `MSYS_NO_PATHCONV=1` and `pwd -W` (scan.sh already does this).
- The parent folder `C:\Users\Lenovo` is a git repo that holds secrets (.ssh, .aws, .kube). Never commit or push from it. This folder has to become its own repo before it goes to GitHub.
