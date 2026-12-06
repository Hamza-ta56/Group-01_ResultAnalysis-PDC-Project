#!/usr/bin/env bash
# scripts/package.sh - build the submission ZIP.
#
# Usage:  GROUP=Group-01 bash scripts/package.sh
#         (or: make package GROUP=Group-01)
#
# The ZIP never contains generated datasets, binaries, object files or
# per-run output spam.  It does contain every result CSV, graph and log.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PARENT="$(dirname "$ROOT")"
GROUP="${GROUP:-Group-01}"
ZIP="$PARENT/${GROUP}_ResultAnalysis.zip"

if [ -f "$ROOT/data/large.csv" ]; then
    echo "note: data/*.csv exists but will be excluded from the archive"
fi

rm -f "$ZIP"

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/pdc_package.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
DEST="$STAGE/${GROUP}_ResultAnalysis"
mkdir -p "$DEST"

tar -C "$ROOT" \
    --exclude='./data/*.csv' \
    --exclude='./data/*.bin' \
    --exclude='./bin' \
    --exclude='./tmp_*' \
    --exclude='./Python' \
    --exclude='./managed-python*' \
    --exclude='./.git' \
    --exclude='./results/run_outputs' \
    --exclude='./report/report.html' \
    --exclude='*.o' \
    --exclude='*.obj' \
    --exclude='*.exe' \
    --exclude='*.zip' \
    -cf - . | tar -C "$DEST" -xf -

cd "$STAGE"
ARCHIVE_ROOT="${GROUP}_ResultAnalysis"
zip -r -q "$ZIP" "$ARCHIVE_ROOT"

echo "created: $ZIP"
echo
echo "Top-level contents:"
unzip -l "$ZIP" | sed -n '1,8p'
echo "..."
echo
echo "Sanity checks:"
# NB: grep without -q, so unzip is not killed by SIGPIPE under `pipefail`.
if unzip -l "$ZIP" | grep "$ARCHIVE_ROOT/data/.*\.csv" >/dev/null; then
    echo "  ERROR: dataset CSV found in archive" >&2
    exit 1
fi
echo "  OK: no dataset CSV in archive"
for must in README.md Makefile src/sequential.c scripts/check_correctness.sh \
            docs/GUIDE_Sajidullah_4995.md docs/GUIDE_Hamza_4962.md \
            docs/GITHUB_PLAN_Sajidullah_4995.md docs/GITHUB_PLAN_Hamza_4962.md \
            report/report.md report/report.pdf report/report.css \
            results/raw_timings.csv results/false_sharing.csv \
            results/graphs/speedup_large.png experiments/false_sharing.c; do
    if unzip -l "$ZIP" | grep "$ARCHIVE_ROOT/$must" >/dev/null; then
        echo "  OK: $must"
    else
        echo "  WARNING: $must missing from archive" >&2
    fi
done
