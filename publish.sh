#!/bin/bash
# Build the whole site, commit it and push it. Run as: make publish m="message"
#
# Only files git already tracks are committed, so drafts and scratch files stay
# private. For a new post, git add its .org, .html and images first.

set -euo pipefail

MSG=${1:-}
if [ -z "$MSG" ]; then
    echo 'Usage: make publish m="Commit message"' >&2
    exit 1
fi

BRANCH=$(git branch --show-current)
if [ "$BRANCH" != "master" ]; then
    echo "On branch '$BRANCH', not master. Nothing done." >&2
    exit 1
fi

bash ./process.sh
make all

# Stop if a category page lists a page that won't exist on the live site.
MISSING=$(grep -l '^\* Posts tagged with' -- *.org \
    | xargs sed -n 's/^- \[\[file:\([^]]*\.html\)\].*/\1/p' | sort -u \
    | while read -r page; do
        git ls-files --error-unmatch "$page" >/dev/null 2>&1 || echo "  $page"
      done)
if [ -n "$MISSING" ]; then
    echo "Not published. The category pages link to pages that aren't in git:" >&2
    echo "$MISSING" >&2
    echo "git add each page, or tag its .org file :draft: and nothing else." >&2
    exit 1
fi

git add -u
if git diff --cached --quiet; then
    echo "Nothing to commit."
else
    git commit -q -m "$MSG"
fi
git push origin master
