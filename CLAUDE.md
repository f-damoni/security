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
- `azure/<n>-<name>` - one folder per deployed project, e.g. `azure/1-storage`. Each has its own backend `key`. Listed in the matrix in `security.yml`.
- `modules/<name>` - reusable Terraform modules with the secure, low-cost settings built in (e.g. `modules/storage-account`). Projects use modules instead of copying resources. When moving a resource into a module, add a `moved` block so it isn't re-created.
- No `bad` examples for now (removed on request); add them back only if the owner asks.
- `scripts/scan.sh <folder>` runs Trivy (misconfig + secret) in Docker; `scripts/table.tpl` formats findings as severity / line / problem / fix; `scripts/tf-summary.sh` writes the same plan/apply summary for both jobs.
- Workflows are split into reusable files; keep it that way and put new logic in a reusable file, not in `security.yml`:
  - `.github/workflows/security.yml` - main pipeline: triggers (PR, push to main, nightly, manual) and which folders run. Gate job "All checks passed" is the required check.
  - `.github/workflows/scan.yml` - reusable: Trivy, zizmor, terraform fmt, bootstrap validate, SARIF upload.
  - `.github/workflows/terraform.yml` - reusable: plan (PR comment per folder, nightly drift check) + apply after approval, for one folder.
  - `.github/actions/terraform-setup` - composite action: install Terraform, init, validate.
- Call same-repo workflows and actions with `$/...` (GitHub self-repository syntax: exact running commit, no checkout). actionlint doesn't know it yet; zizmor and GitHub do.

## Rules
- Never run `terraform apply` locally. Changes reach Azure only through the pipeline, after the owner approves. The one exception is `azure/0-bootstrap` (state storage + the pipeline's own identities), which an admin applies locally and only with the owner's go-ahead.
- All Azure resources are managed by Terraform, not created by hand with the CLI or portal.
- Azure: subscription "Subscription real", resource group `rg-security-demo`, region `northeurope` (westeurope refuses new resources). State in storage account `sttfstate37fecb`, container `tfstate`. GitHub logs in with OIDC, no secrets. Two apps, both managed in `azure/0-bootstrap`: `github-security-demo-plan` (Reader on the resource group, trusted from PRs and `main`) and `github-security-demo-deploy` (Contributor, trusted only from the `azure-dev` environment); both have Storage Blob Data Contributor on the `tfstate` container only. Client IDs are repo variables `AZURE_PLAN_CLIENT_ID` / `AZURE_DEPLOY_CLIENT_ID`.
- This repo uses GitHub's immutable OIDC subject: `repo:f-damoni@313397671/security@1513068270:<context>`. Federated credentials must use that form, not `repo:f-damoni/security:...`.
- Never close, dismiss or delete security alerts, scan analyses or bot review comments by hand. Alerts must close by themselves when the pipeline scans again and the problem is gone. Keep the SARIF upload category fixed as `trivy` and scan the whole repo, so a removed problem or deleted file is picked up by the next scan of `main`.
- Scanner is Trivy only (no checkov). A finding that isn't fixed gets `#trivy:ignore:<ID>` directly above the resource, with the reason in a comment line above the ignores. Say `COST dev` when it is ignored to save money.
- In deployed code and modules, use the cheapest secure option: Standard/LRS, Free tiers, small SKUs, tags `env` and `cost-center`.
- After changing Terraform code, run `bash scripts/scan.sh <folder>`: it must PASS.
- On Windows Git Bash, Docker volume paths need `MSYS_NO_PATHCONV=1` and `pwd -W` (scan.sh already does this).
- This folder is its own repo (github.com/f-damoni/security, public). The parent folder `C:\Users\Lenovo` is a separate git repo that holds secrets (.ssh, .aws, .kube): never commit or push from it.
- Make changes on a branch and open a pull request; don't push straight to `main`.
