#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Turn Terraform output into a short Markdown summary for GitHub.
# Used by both the plan job and the apply job, so they look the same:
#
#   ## <title>
#   Plan: 1 to add ...        (or "Apply complete! ..." after an apply)
#   | Action | Resource |     one row per resource that is added/changed/deleted
#   Full output               folded, click to open
#
# Usage (run inside the Terraform folder):
#   tf-summary.sh "Terraform plan"  plan.txt tfplan              > summary.md
#   tf-summary.sh "Terraform apply" plan.txt tfplan apply.txt    > summary.md
# -----------------------------------------------------------------------------
set -euo pipefail

TITLE="$1"        # heading
PLAN_TXT="$2"     # text output of "terraform plan"
PLAN_BIN="$3"     # saved plan file (terraform plan -out=...)
APPLY_TXT="${4:-}" # text output of "terraform apply" (only in the apply job)

echo "## $TITLE"
echo

# 1. One-line result
echo '```'
if [ -n "$APPLY_TXT" ]; then
  grep -E "^Apply complete|^No changes" "$APPLY_TXT" || echo "Apply did not finish - see full output"
else
  grep -E "^Plan:|^No changes" "$PLAN_TXT" || echo "Plan did not finish - see full output"
fi
echo '```'
echo

# 2. Table: one row per resource with its action. Unchanged and read-only items are left out.
ROWS=$(terraform show -json "$PLAN_BIN" | jq -r '.resource_changes[]?
  | select(.change.actions != ["no-op"] and .change.actions != ["read"])
  | (.change.actions | join(" + ") | sub("create";"➕ add") | sub("delete";"🗑️ delete") | sub("update";"✏️ change")) as $action
  | "| \($action) | `\(.address)` |"')
if [ -n "$ROWS" ]; then
  echo "| Action | Resource |"
  echo "|---|---|"
  echo "$ROWS"
else
  echo "_Nothing to change - Azure already matches the code._"
fi
echo

# 3. Full output, folded
echo "<details><summary>Full output</summary>"
echo
echo '```'
if [ -n "$APPLY_TXT" ]; then
  cat "$APPLY_TXT"
else
  # skip the "Refreshing state..." noise, start at the actual plan
  sed -n '/Terraform will perform\|No changes/,$p' "$PLAN_TXT"
fi
echo '```'
echo "</details>"
