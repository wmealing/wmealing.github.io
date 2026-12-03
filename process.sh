#!/bin/bash

echo "Starting batch conversion..."

# 1. Convert all regular org files to HTML
for f in *.org; do
    # Skip setupfile and index-generating files
    if [[ "$f" != "setupfile.org" && "$f" != "systems.org" && "$f" != "security.org" && "$f" != "tooling.org" && "$f" != "personal.org" ]]; then
        echo "Converting $f to HTML..."
        # We use --eval to ignore broken links so the export finishes.
        # prefer-user-labels matches init.el, so headings keep their stable
        # ID-... anchors instead of fresh random org... ones on every build.
        emacs --batch -l ./canonical.el "$f" --eval '(setq org-export-with-broken-links t org-html-prefer-user-labels t)' -f org-html-export-to-html
    fi
done

# 2. Generate category and subcategory index pages. category-process.sh
# owns their titles and descriptions; generating them here as well used
# to overwrite those with the old "Category: X" pages.
bash ./category-process.sh

echo "Batch conversion and category generation complete."
