# Azure security scanning - step by step

Free tool: **checkov** (runs in Docker Desktop, nothing to install).

## Step 1 - Storage Account
    bash scripts/scan.sh azure/1-storage/bad    # FAIL: 10 problems
    bash scripts/scan.sh azure/1-storage/good   # PASS

Skipped checks in `good/main.tf` have a written reason (`#checkov:skip=ID:reason`),
mostly to save cost in dev.

## CI/CD (GitHub Actions)
`.github/workflows/security.yml` runs on every pull request, on push to `main`,
and from the **Run workflow** button. It uses free GitHub runners
(free for public repos; private repos get 2,000 minutes a month).

| Job | Scans | Result |
|---|---|---|
| `gate` | everything except `bad/` | must pass, otherwise the PR is blocked |
| `demo-bad` | only `bad/` | fails on purpose to show findings; doesn't block |

The findings appear as a table on the run page (Actions → run → Summary).
To block merges: Settings → Branches → add a rule for `main` → require the
`Scan Azure Terraform (must pass)` check.
