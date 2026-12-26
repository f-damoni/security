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

## CI/CD (GitHub Actions)
`.github/workflows/security.yml` runs on every pull request, on push to `main`,
and from the **Run workflow** button. Free GitHub runners.

| Job | Scans | Result |
|---|---|---|
| `gate` | everything except `bad/` | must pass, otherwise the PR is blocked |
| `demo-bad` | only `bad/` | fails on purpose to show findings; doesn't block |

Where to see results:
- **Actions → run → Summary**: table with severity, line, problem, fix
- **Security → Code scanning**: every finding as an alert, linked to the exact line
- **Pull requests**: new findings are annotated on the changed line

To block merges: Settings → Branches → add a rule for `main` → require the
`Scan Azure Terraform (must pass)` check.
