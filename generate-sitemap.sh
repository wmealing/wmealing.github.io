#!/bin/bash
# Build sitemap.xml from the pages in the repository instead of crawling
# the live site. The old crawler (sitemap_maker --depth 2) only found pages
# within two clicks of the homepage, so every run silently dropped whatever
# was deeper: category pages, HTML-only pages, older posts.
#
# A page is listed when it is tracked by git (git add a new post before
# running make) and is not:
#   - disallowed in robots.txt (fragments like navbar.html),
#   - a Google Search Console verification file,
#   - a redirect stub left at a renamed page's old URL.
#
# lastmod is the date of the last commit touching the page's .org source,
# or the .html itself when there is no .org. Every build regenerates all
# the HTML, so file mtimes say nothing about when content changed.

set -euo pipefail

BASE="https://wmealing.bluegum.systems/"
OUT="sitemap.xml"
TODAY=$(date +%Y-%m-%d)

DISALLOWED=$(sed -n 's#^Disallow: /##p' robots.txt)

lastmod() {
    local src=$1
    local d
    d=$(git log -1 --format=%cs -- "$src" 2>/dev/null || true)
    # Staged but never committed: it is new today.
    echo "${d:-$TODAY}"
}

{
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'

    git ls-files '*.html' | sort | while read -r page; do
        if grep -qxF "$page" <<<"$DISALLOWED"; then continue; fi
        # Verification files are google<hex>.html; don't catch google-hates-my-site.
        case "$page" in google[0-9a-f]*.html|*/*) continue ;; esac
        if grep -q 'http-equiv="refresh"' "$page"; then continue; fi

        src="${page%.html}.org"
        [ -f "$src" ] || src="$page"

        # The homepage is canonicalised to the bare base URL (canonical.el).
        if [ "$page" = "index.html" ]; then loc="$BASE"; else loc="$BASE$page"; fi

        echo '<url>'
        echo "<loc>$loc</loc>"
        echo "<lastmod>$(lastmod "$src")</lastmod>"
        echo '</url>'
    done

    echo '</urlset>'
} > "$OUT"

echo "Wrote $(grep -c '<loc>' "$OUT") URLs to $OUT"
