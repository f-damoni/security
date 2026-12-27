# Azure security scanning - step by step

Free tool: **Trivy** (runs in Docker Desktop, nothing to install).
Every finding shows **severity, exact line and the fix**.

## Scan locally
    bash scripts/scan.sh env/dev      # PASS
    bash scripts/scan.sh env/prod     # PASS
    bash scripts/scan.sh modules      # PASS
    bash scripts/scan.sh bootstrap    # PASS
    bash scripts/scan.sh helm         # PASS (Kubernetes settings of the Helm chart)

Each finding shows severity, file:line, problem and fix, e.g.:

| Severity | Line | Problem | Fix |
|---|---|---|---|
| CRITICAL | main.tf:13 | Minimum TLS version should be TLS1_2 or higher | Use a more recent TLS version |

Accepted findings use `#trivy:ignore:<ID>` directly above the resource, with the
reason in a comment (mostly to save cost in dev).

## CI/CD - scan, plan, approve, apply - dev
Free GitHub runners. Azure login uses OIDC, so no passwords are stored in GitHub.
## Folders
| Folder | What |
|---|---|
| `bootstrap/` | state storage, resource groups and the GitHub identities. Applied once, locally, by an admin |
| `env/dev/storage/`, `env/dev/identity/` | dev, one folder per part. Each calls a module, has its own state file and its own deploy workflow |
| `env/prod/` | prod (storage). Not in the pipeline for now; code kept for later |
| `modules/storage-account/` | secure, low-cost storage account |
| `modules/managed-identity/` | user-assigned managed identity (free), with no rights by default |
| `helm/demo-app/` | Helm chart example with secure Kubernetes settings. Scanned only, not deployed (no AKS) |

Every Terraform folder uses the same files: `versions.tf` (versions + state backend),
`providers.tf`, `locals.tf` (names and tags), `main.tf` (resources / module calls),
`outputs.tf`; modules also have `variables.tf`. `moved.tf` / `imports.tf` only where needed.

| Workflow | When | What runs |
|---|---|---|
| `pr-checks.yml` | every pull request | the ONE PR workflow: security scan (always, once) + Terraform format/plan if Terraform changed + Helm checks/plan if Helm changed -> **All checks passed** (required; a failed plan blocks the merge). Never changes Azure |
| `nightly-scan.yml` | every night 05:00 UTC (or Run workflow) | everything: scan, format, Helm, Terraform plans. Fails on **drift**. Never changes Azure |
| `deploy-dev-storage.yml` | merge to `main` that changes `env/dev/storage`, `modules/storage-account` or the terraform workflows (or Run workflow by hand) | scan -> plan -> **your Approve** (azure-dev) -> apply |
| `deploy-dev-helm.yml` | merge to `main` that changes `helm/demo-app` or the helm workflows (or Run workflow by hand) | scan -> Helm validate + security -> Helm plan -> **your Approve** (azure-dev) -> Helm apply. **Apply is skipped until AKS exists** |
| `deploy-dev-identity.yml` | merge to `main` that changes `env/dev/identity`, `modules/managed-identity` or the terraform workflows (or Run workflow by hand) | scan -> plan -> **your Approve** (azure-dev) -> apply |

Reusable building blocks:

| File | Does |
|---|---|
| `.github/workflows/reusable-changes.yml` | which parts a PR touches, so a Helm-only PR skips Terraform and the other way round |
| `.github/workflows/reusable-security-scan.yml` | **security**: Trivy (Terraform settings + secrets), zizmor (workflows), alerts in the Security tab |
| `.github/workflows/reusable-terraform-format.yml` | code style: terraform fmt + bootstrap validate |
| `.github/workflows/reusable-helm-validate.yml` | Helm: lint + Kubernetes schema (kubeconform) |
| `.github/workflows/reusable-helm-security.yml` | Helm: Trivy on the chart, table + PR comment. Fails on findings |
| `.github/workflows/reusable-helm-plan.yml` | Helm: what would change (rendered diff) + PR comment. Installs nothing |
| `.github/workflows/reusable-helm-apply.yml` | Helm: `helm upgrade --install --atomic` after approval. Skipped until AKS exists |
| `.github/workflows/reusable-terraform-plan.yml` | plan one folder (read-only identity, PR comment, drift check) |
| `.github/workflows/reusable-terraform-apply.yml` | apply one folder after approval (deploy identity) |
| `.github/actions/terraform-setup` | install Terraform, init, validate |

Each environment has its own deploy identity: the dev one can't touch prod.

To add a new part: write (or reuse) a module in `modules/`, create a folder like
`env/dev/<part>` that calls it (own backend `key`), add the folder to the matrix in
`pr-checks.yml` and `nightly-scan.yml`, and copy a `deploy-dev-<part>.yml` with the new folder and paths.

Plan and apply show the same summary: the result line, a table with each resource as
**add**, **change** or **delete**, and the full output folded. The apply job saves a
plan and applies exactly that file, so the summary is precisely what changed.

Where to see results:
- **Pull request**: plan comment; new findings marked on the changed line
- **Actions -> run -> Summary**: findings table (severity, line, problem, fix) and the plan
- **Security -> Code scanning**: every finding as an alert, linked to the exact line
- **Approve**: Actions -> deploy run -> "Review deployments" -> azure-dev -> Approve

Azure (North Europe): dev = `rg-security-demo`, prod = `rg-security-prod`, Terraform
state in `sttfstate37fecb`. Cost: a few cents a month per environment.
