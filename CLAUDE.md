# CLAUDE.md

Learning kit for security scanning and deployment of Azure Terraform in CI/CD. The owner is a DevOps engineer.

## How to work here
- Go step by step, one small example at a time. Finish and explain a step before starting the next one.
- Keep it minimal: as few files as possible, and delete anything that isn't needed.
- Follow security best practice everywhere: least privilege, separate identities for plan (read-only) and deploy (approval only), OIDC with no stored secrets, actions pinned by commit SHA, images pinned by digest, `persist-credentials: false`, per-job `permissions`.
- Use free tools only. Low Azure cost matters a lot.
- Don't add AKS until the owner asks for it.

## Layout
- `bootstrap` - state storage and the pipeline identities (applied locally, once).
- `env/dev/<part>` - one folder per part of dev (`storage`, `identity`), each with its own backend `key` (`1-storage.tfstate` kept for storage, `dev-identity.tfstate`) and its own deploy workflow. `env/prod` is still one folder (storage, key `prod.tfstate`) and is NOT in any workflow for now (owner's choice); its `stsecprod37fecb` stays in Azure. Add prod back to the pipeline only when the owner asks. Folders only call modules and set names/tags in `locals.tf`. Every folder is listed in the matrix in `pr-checks.yml`.
- `modules/<name>` - reusable Terraform modules with the secure, low-cost settings built in (`modules/storage-account`, `modules/managed-identity`). Environments use modules instead of copying resources.
- Every Terraform folder is split the same way: `versions.tf` (terraform + backend), `providers.tf`, `locals.tf`, `main.tf`, `outputs.tf`; modules add `variables.tf`; `moved.tf` / `imports.tf` only when needed. Bootstrap also has `identities.tf`. When moving a resource into a module, add a `moved` block so it isn't re-created.
- `helm/demo-app` - Helm chart example (secure pod settings, image pinned by digest). Scanned by Trivy misconfig in the security scan and checked by the reusable-helm-* workflows; deploy-dev-helm.yml exists but its apply is skipped until AKS exists. Image vulnerability scan: later, when the owner asks.
- No `bad` examples for now (removed on request); add them back only if the owner asks.
- `scripts/scan.sh <folder>` runs Trivy (misconfig + secret) in Docker; `scripts/table.tpl` formats findings as severity / line / problem / fix; `scripts/tf-summary.sh` writes the same plan/apply summary for both jobs.
- Two environments, dev and prod, built from the same modules.
- Workflows are split into reusable files; keep it that way and put new logic in a reusable file, not in an entry workflow:
  - `.github/workflows/pr-checks.yml` - entry: every PR only. Runs only what the PR touches (reusable-changes.yml); security scan + format always. Gate job "All checks passed" is the required check. Never applies.
  - `.github/workflows/nightly-scan.yml` - entry: schedule 05:00 UTC + manual Run workflow only (not on PR or push). Everything: scan, format, Helm, Terraform plans with drift check. Gate job "Nightly result". Never applies.
  - `.github/workflows/deploy-dev-storage.yml`, `deploy-dev-identity.yml` - entry, one per folder: automatic on a merge to main that changes that folder, the module it calls or the terraform workflows, or manual Run workflow. Scan -> plan -> approval (`azure-dev`) -> apply.
  - `.github/workflows/reusable-changes.yml` - reusable: what a PR changed. On a PR, Helm jobs run only if `helm/` or Helm workflows changed, Terraform plans only if `env/`, `modules/`, `bootstrap/` or Terraform workflows changed; changes to the checks workflow, `scripts/` or `.github/actions/` run both. Security scan + format always run. Main and nightly run everything. The gate accepts "skipped" only for an untouched part.
  - `.github/workflows/reusable-security-scan.yml` - reusable: the security scan - Trivy (Terraform + secrets), zizmor (workflows), SARIF upload to Security -> Code scanning.
  - `.github/workflows/deploy-dev-helm.yml` - entry: demo-app (Helm). Scan -> validate + security -> plan -> approval (`azure-dev`) -> apply. Apply is skipped until the repo variable `AKS_CLUSTER_NAME` is set (no AKS yet).
  - `.github/workflows/reusable-helm-validate.yml` / `-security.yml` / `-plan.yml` / `-apply.yml` - reusable Helm steps, same split as Terraform. Plan = rendered diff vs the PR base or previous commit. Apply = OIDC `az login` (no third-party action), kubelogin, Helm binary checksum-verified, `helm upgrade --install --atomic`. `scripts/pr-comment.sh` posts/updates one PR comment per marker.
  - Workflow `name:` format: entries `PR checks - ...` / `Nightly scan - ...` / `Deploy <env> - <part> (<tool>)`; reusable `Reusable - <Tool> <step>`.
  - `.github/workflows/reusable-terraform-format.yml` - reusable: code style, not security - terraform fmt + bootstrap validate (pr-checks.yml only).
  - `.github/workflows/reusable-terraform-plan.yml` - reusable: plan `env/<environment>` (PR comment per env, nightly drift check). Read-only identity.
  - `.github/workflows/reusable-terraform-apply.yml` - reusable: apply `env/<environment>` after approval, main only. Deploy identity.
  - `.github/actions/terraform-setup` - composite action: install Terraform, init, validate.
- Call same-repo workflows and actions with `$/...` (GitHub self-repository syntax: exact running commit, no checkout). actionlint doesn't know it yet; zizmor and GitHub do.

## Rules
- Never run `terraform apply` locally. Changes reach Azure only through the deploy-* workflows, after the owner approves. The one exception is `bootstrap` (state storage + the pipeline's own identities), which an admin applies locally and only with the owner's go-ahead.
- All Azure resources are managed by Terraform, not created by hand with the CLI or portal.
- Azure: subscription "Subscription real", region `northeurope` (westeurope refuses new resources). Dev = resource group `rg-security-demo` (also holds the state), prod = `rg-security-prod`. State in storage account `sttfstate37fecb`, container `tfstate`. GitHub logs in with OIDC, no secrets. Three apps, all managed in `bootstrap`: `github-security-demo-plan` (Reader on dev and prod, trusted from PRs and `main`), `github-security-demo-deploy-dev` (Contributor on dev only, trusted only from environment `azure-dev`) and `github-security-demo-deploy-prod` (Contributor on prod only, trusted only from `azure-prod`); all have Storage Blob Data Contributor on the `tfstate` container only. `AZURE_PLAN_CLIENT_ID` is a repo variable; `AZURE_DEPLOY_CLIENT_ID` is an environment variable on `azure-dev` and `azure-prod`.
- This repo uses GitHub's immutable OIDC subject: `repo:f-damoni@313397671/security@1513068270:<context>`. Federated credentials must use that form, not `repo:f-damoni/security:...`.
- Never close, dismiss or delete security alerts, scan analyses or bot review comments by hand. Alerts must close by themselves when the pipeline scans again and the problem is gone. Keep the SARIF upload category fixed as `trivy` and scan the whole repo, so a removed problem or deleted file is picked up by the next scan of `main`.
- Scanner is Trivy only (no checkov). A finding that isn't fixed gets `#trivy:ignore:<ID>` directly above the resource, with the reason in a comment line above the ignores. Say `COST dev` when it is ignored to save money.
- In deployed code and modules, use the cheapest secure option: Standard/LRS, Free tiers, small SKUs, tags `env` and `cost-center`.
- After changing Terraform code, run `bash scripts/scan.sh <folder>`: it must PASS.
- On Windows Git Bash, Docker volume paths need `MSYS_NO_PATHCONV=1` and `pwd -W` (scan.sh already does this).
- This folder is its own repo (github.com/f-damoni/security, public). The parent folder `C:\Users\Lenovo` is a separate git repo that holds secrets (.ssh, .aws, .kube): never commit or push from it.
- Make changes on a branch and open a pull request; don't push straight to `main`.
