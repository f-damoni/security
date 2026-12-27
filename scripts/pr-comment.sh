#!/usr/bin/env bash
# Posts a file as ONE comment on the pull request, and updates it on the next push
# instead of adding a new one. A hidden marker in the first line finds the comment.
#
#   bash scripts/pr-comment.sh "<marker text>" file.md
#
# Needs env: GH_TOKEN, REPO (owner/name), PR_NUMBER. Used by the Helm check.
set -euo pipefail
MARKER="<!-- $1 -->"
FILE="$2"

{ echo "$MARKER"; cat "$FILE"; } > comment.md
ID=$(MARKER="$MARKER" gh api "repos/$REPO/issues/$PR_NUMBER/comments" --paginate \
       --jq '.[] | select(.body | startswith(env.MARKER)) | .id' | head -n1)
if [ -n "$ID" ]; then
  gh api -X PATCH "repos/$REPO/issues/comments/$ID" -F body=@comment.md > /dev/null
else
  gh pr comment "$PR_NUMBER" --repo "$REPO" --body-file comment.md
fi
