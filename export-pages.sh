#!/bin/bash
# Export org files to HTML: bash export-pages.sh a.org b.org ...
#
# Starting Emacs costs far more than exporting a page, so the files are split
# between a few Emacsen running at once. Two cores are left free; set JOBS to
# override. Exits non-zero if any page failed, after trying all of them.

set -uo pipefail

[ $# -gt 0 ] || exit 0

JOBS=${JOBS:-$(( $(getconf _NPROCESSORS_ONLN) - 2 ))}
[ "$JOBS" -ge 1 ] || JOBS=1
PER_JOB=$(( ($# + JOBS - 1) / JOBS ))

if ! printf '%s\0' "$@" | xargs -0 -n "$PER_JOB" -P "$JOBS" \
    emacs --batch -l ./canonical.el -l ./export-pages.el -f wm/export-pages; then
    echo "Some pages did not export. Look for EXPORT FAILED above." >&2
    exit 1
fi
