#!/bin/bash

echo "Starting batch conversion..."

# 1. Convert all regular org files to HTML
STATUS=0
PAGES=()
for f in *.org; do
    # Skip setupfile, and the index pages category-process.sh regenerates
    [ "$f" = "setupfile.org" ] && continue
    grep -q '^\* Posts tagged with' "$f" && continue
    PAGES+=("$f")
done
bash ./export-pages.sh "${PAGES[@]}" || STATUS=1

# 2. Generate category and subcategory index pages. category-process.sh
# owns their titles and descriptions; generating them here as well used
# to overwrite those with the old "Category: X" pages.
bash ./category-process.sh || STATUS=1

if [ "$STATUS" -ne 0 ]; then
    echo "Build failed: at least one page did not export." >&2
    exit 1
fi

echo "Batch conversion and category generation complete."
