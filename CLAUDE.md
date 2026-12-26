# CLAUDE.md

Learning kit for security scanning and deployment of Azure Terraform in CI/CD. The owner is a DevOps engineer.

## How to work here
- Go step by step, one small example at a time. Finish and explain a step before starting the next one.
- Keep it minimal: as few files as possible, and delete anything that isn't needed.
- Follow security best practice everywhere: least privilege, separate identities for plan (read-only) and deploy (approval only), OIDC with no stored secrets, actions pinned by commit SHA, images pinned by digest, `persist-credentials: false`, per-job `permissions`.
- Use free tools only. Low Azure cost matters a lot.
- Don't add AKS until the owner asks for it.

## Layout
- `azure/0-bootstrap` - state storage and the pipeline identities (applied locally, once).
- `azure/1-storage/good` - the code the pipeline deploys. Must pass the scan.
- No `bad` examples for now (removed on request); add them back only if the owner asks.
- `scripts/scan.sh <folder>` runs Trivy in Docker; `scripts/table.tpl` formats findings as severity / line / problem / fix; `scripts/tf-summary.sh` writes the same plan/apply summary (result line, table of add/change/delete, full output) for both jobs.
- `.github/workflows/security.yml` is the only workflow: Trivy scan -> terraform plan (posted on the PR) -> apply on `main` after approval in the `azure-dev` environment. Only `azure/1-storage/good` is deployed.

## Rules
- Never run `terraform apply` locally. Changes reach Azure only through the pipeline, after the owner approves. The one exception is `azure/0-bootstrap` (state storage + the pipeline's own identities), which an admin applies locally and only with the owner's go-ahead.
- All Azure resources are managed by Terraform, not created by hand with the CLI or portal.
- Azure: subscription "Subscription real", resource group `rg-security-demo`, region `northeurope` (westeurope refuses new resources). State in storage account `sttfstate37fecb`, container `tfstate`. GitHub logs in with OIDC, no secrets. Two apps, both managed in `azure/0-bootstrap`: `github-security-demo-plan` (Reader on the resource group, trusted from PRs and `main`) and `github-security-demo-deploy` (Contributor, trusted only from the `azure-dev` environment); both have Storage Blob Data Contributor on the `tfstate` container only. Client IDs are repo variables `AZURE_PLAN_CLIENT_ID` / `AZURE_DEPLOY_CLIENT_ID`.
- This repo uses GitHub's immutable OIDC subject: `repo:f-damoni@313397671/security@1513068270:<context>`. Federated credentials must use that form, not `repo:f-damoni/security:...`.
- Never close, dismiss or delete security alerts, scan analyses or bot review comments by hand. Alerts must close by themselves when the pipeline scans again and the problem is gone. Keep the SARIF upload category fixed as `trivy` and scan the whole repo, so a removed problem or deleted file is picked up by the next scan of `main`.
- Scanner is Trivy only (no checkov). A finding that isn't fixed gets `#trivy:ignore:<ID>` directly above the resource, with the reason in a comment line above the ignores. Say `COST dev` when it is ignored to save money.
- In `good` examples, use the cheapest secure option: Standard/LRS, Free tiers, small SKUs, tags `env` and `cost-center`.
- After changing Terraform code, run `bash scripts/scan.sh <folder>`: it must PASS.
- On Windows Git Bash, Docker volume paths need `MSYS_NO_PATHCONV=1` and `pwd -W` (scan.sh already does this).
- This folder is its own repo (github.com/f-damoni/security, public). The parent folder `C:\Users\Lenovo` is a separate git repo that holds secrets (.ssh, .aws, .kube): never commit or push from it.
- Make changes on a branch and open a pull request; don't push straight to `main`.
