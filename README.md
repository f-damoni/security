# Azure security scanning - step by step

Free tool: **Trivy** (runs in Docker Desktop, nothing to install).
Every finding shows **severity, exact line and the fix**.

## Scan locally
    bash scripts/scan.sh azure/1-storage/good   # PASS
    bash scripts/scan.sh azure/0-bootstrap      # PASS

Each finding shows severity, file:line, problem and fix, e.g.:

| Severity | Line | Problem | Fix |
|---|---|---|---|
| CRITICAL | main.tf:13 | Minimum TLS version should be TLS1_2 or higher | Use a more recent TLS version |

Accepted findings use `#trivy:ignore:<ID>` directly above the resource, with the
reason in a comment (mostly to save cost in dev).

## CI/CD - one workflow: scan, plan, approve, apply
`.github/workflows/security.yml`, on free GitHub runners. Azure login uses OIDC, so
no passwords are stored in GitHub.

| When | What runs |
|---|---|
| Pull request | security scan -> `terraform plan`, posted as a comment on the PR |
| Merge to `main` | scan -> plan -> **waits for your Approve** -> `terraform apply` |
| Actions -> Run workflow | same as merge to `main` |

Plan and apply show the same summary: the result line, a table with each resource as
**add**, **change** or **delete**, and the full output folded. The apply job saves a
plan and applies exactly that file, so the summary is precisely what changed.

Where to see results:
- **Pull request**: plan comment; new findings marked on the changed line
- **Actions -> run -> Summary**: findings table (severity, line, problem, fix) and the plan
- **Security -> Code scanning**: every finding as an alert, linked to the exact line
- **Approve**: Actions -> run -> "Review deployments" -> azure-dev -> Approve

Azure: resource group `rg-security-demo` (North Europe), Terraform state in
`sttfstate37fecb`. Cost: a few cents a month.
