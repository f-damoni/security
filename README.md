# Azure security scanning - step by step

Free tool: **Trivy** (runs in Docker Desktop, nothing to install).
Every finding shows **severity, exact line and the fix**.

## Scan locally
    bash scripts/scan.sh env/dev      # PASS
    bash scripts/scan.sh env/prod     # PASS
    bash scripts/scan.sh modules      # PASS
    bash scripts/scan.sh bootstrap    # PASS

Each finding shows severity, file:line, problem and fix, e.g.:

| Severity | Line | Problem | Fix |
|---|---|---|---|
| CRITICAL | main.tf:13 | Minimum TLS version should be TLS1_2 or higher | Use a more recent TLS version |

Accepted findings use `#trivy:ignore:<ID>` directly above the resource, with the
reason in a comment (mostly to save cost in dev).

## CI/CD - scan, plan, approve, apply - dev and prod
Free GitHub runners. Azure login uses OIDC, so no passwords are stored in GitHub.
## Folders
| Folder | What |
|---|---|
| `bootstrap/` | state storage, resource groups and the GitHub identities. Applied once, locally, by an admin |
| `env/dev/`, `env/prod/` | one folder per environment. Each calls the modules and has its own state file |
| `modules/storage-account/` | secure, low-cost storage account, reused by both environments |

Every Terraform folder uses the same files: `versions.tf` (versions + state backend),
`providers.tf`, `locals.tf` (names and tags), `main.tf` (resources / module calls),
`outputs.tf`; modules also have `variables.tf`. `moved.tf` / `imports.tf` only where needed.

| Workflow | When | What runs |
|---|---|---|
| `checks.yml` | every PR, merge to `main`, every night | scan -> plan dev + prod (PR comment per env). Never changes Azure. Nightly: fails on **drift** |
| `deploy-dev.yml` | merge to `main` that changes `env/dev`, `modules` or the terraform workflows (or Run workflow by hand) | scan -> plan dev -> **your Approve** (azure-dev) -> apply |
| `deploy-prod.yml` | merge to `main` that changes `env/prod`, `modules` or the terraform workflows (or Run workflow by hand) | scan -> plan prod -> **your Approve** (azure-prod) -> apply |

Reusable building blocks:

| File | Does |
|---|---|
| `.github/workflows/reusable-scan.yml` | Trivy (settings + secrets), zizmor (workflows), terraform fmt |
| `.github/workflows/reusable-terraform-plan.yml` | plan `env/<env>` (read-only identity, PR comment, drift check) |
| `.github/workflows/reusable-terraform-apply.yml` | apply `env/<env>` after approval (deploy identity) |
| `.github/actions/terraform-setup` | install Terraform, init, validate |

Each environment has its own deploy identity: the dev one can't touch prod.

To add a resource to both environments: write (or reuse) a module in `modules/`, then call
it from `env/dev/main.tf` and `env/prod/main.tf`.

Plan and apply show the same summary: the result line, a table with each resource as
**add**, **change** or **delete**, and the full output folded. The apply job saves a
plan and applies exactly that file, so the summary is precisely what changed.

Where to see results:
- **Pull request**: plan comment; new findings marked on the changed line
- **Actions -> run -> Summary**: findings table (severity, line, problem, fix) and the plan
- **Security -> Code scanning**: every finding as an alert, linked to the exact line
- **Approve**: Actions -> deploy run -> "Review deployments" -> azure-dev / azure-prod -> Approve

Azure (North Europe): dev = `rg-security-demo`, prod = `rg-security-prod`, Terraform
state in `sttfstate37fecb`. Cost: a few cents a month per environment.
