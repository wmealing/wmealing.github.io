#!/bin/bash

echo "Starting batch conversion..."

# 1. Convert all regular org files to HTML, several at a time. Each page
# still gets its own Emacs, so pages can't affect one another. Two cores are
# left free; set JOBS to override.
JOBS=${JOBS:-$(( $(getconf _NPROCESSORS_ONLN) - 2 ))}
[ "$JOBS" -ge 1 ] || JOBS=1
export JOBS

for f in *.org; do
    # Skip setupfile, and the index pages category-process.sh regenerates
    case "$f" in
        setupfile.org) continue ;;
    esac
    grep -q '^\* Posts tagged with' "$f" && continue
    printf '%s\0' "$f"
done | xargs -0 -n 1 -P "$JOBS" sh -c '
    echo "Converting $1 to HTML..."
    # We use --eval to ignore broken links so the export finishes.
    # prefer-user-labels matches init.el, so headings keep their stable
    # ID-... anchors instead of fresh random org... ones on every build.
    emacs --batch -l ./canonical.el "$1" --eval "(setq org-export-with-broken-links t org-html-prefer-user-labels t)" -f org-html-export-to-html
' sh

# 2. Generate category and subcategory index pages. category-process.sh
# owns their titles and descriptions; generating them here as well used
# to overwrite those with the old "Category: X" pages.
bash ./category-process.sh

echo "Batch conversion and category generation complete."
