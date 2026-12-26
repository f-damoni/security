# Azure security scanning - step by step

Free tool: **Trivy** (runs in Docker Desktop, nothing to install).
Every finding shows **severity, exact line and the fix**.

## Step 1 - Storage Account
    bash scripts/scan.sh azure/1-storage/bad    # FAIL: 7 findings (2 CRITICAL, 3 HIGH, 2 MEDIUM)
    bash scripts/scan.sh azure/1-storage/good   # PASS

Example output:

| Severity | Line | Problem | Fix |
|---|---|---|---|
| CRITICAL | main.tf:13 | Minimum TLS version should be TLS1_2 or higher | Use a more recent TLS version |
| HIGH | main.tf:12 | Only accept transfers over secure connections | Only allow secure connections |

Accepted findings in `good/main.tf` use `#trivy:ignore:<ID>` directly above the
resource, with the reason in a comment (mostly to save cost in dev).

## CI/CD - one workflow: scan, plan, approve, apply
`.github/workflows/security.yml`, on free GitHub runners. Azure login uses OIDC, so
no passwords are stored in GitHub.

| When | What runs |
|---|---|
| Pull request | security scan -> `terraform plan`, posted as a comment on the PR |
| Merge to `main` | scan -> plan -> **waits for your Approve** -> `terraform apply` |
| Actions -> Run workflow | same as merge to `main` |

The plan shows each resource as **add**, **change** or **delete**, with the full plan
under "Full plan".

Where to see results:
- **Pull request**: plan comment; new findings marked on the changed line
- **Actions -> run -> Summary**: findings table (severity, line, problem, fix) and the plan
- **Security -> Code scanning**: every finding as an alert, linked to the exact line
- **Approve**: Actions -> run -> "Review deployments" -> azure-dev -> Approve

Azure: resource group `rg-security-demo` (North Europe), Terraform state in
`sttfstate37fecb`. Cost: a few cents a month.
