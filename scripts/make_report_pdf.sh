#!/usr/bin/env bash
# scripts/make_report_pdf.sh - render report/report.md to report/report.pdf.
#
# Preferred path: pandoc + XeLaTeX (the command documented in the README for the
# lab machines).  If LaTeX is unavailable, pandoc produces a self-contained HTML
# file and a Chromium-based browser (Edge/Chrome) prints it to PDF.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Run from report/ so relative image paths (../results/graphs, diagrams/) work.
cd "$ROOT/report" || exit 1
REPORT="report.md"
PDF="report.pdf"
HTML="report.html"
CSS="report.css"

if [ ! -f "$REPORT" ]; then
    echo "error: $REPORT not found" >&2
    exit 1
fi

find_tool() {
    local name="$1"
    if command -v "$name" >/dev/null 2>&1; then
        command -v "$name"
        return 0
    fi
    for cand in \
        "/c/Users/Administrator/AppData/Local/Pandoc/$name.exe" \
        "/c/Program Files/Pandoc/$name.exe" \
        "/c/Program Files (x86)/Pandoc/$name.exe"; do
        if [ -x "$cand" ]; then
            echo "$cand"
            return 0
        fi
    done
    return 1
}

PANDOC="$(find_tool pandoc)" || {
    echo "pandoc not found. Install pandoc, or generate the PDF with:"
    echo "  pandoc $REPORT -o $PDF --pdf-engine=xelatex"
    exit 1
}

echo "Using pandoc: $PANDOC"

if command -v xelatex >/dev/null 2>&1 || command -v pdflatex >/dev/null 2>&1; then
    ENGINE="xelatex"
    command -v xelatex >/dev/null 2>&1 || ENGINE="pdflatex"
    echo "Using LaTeX engine: $ENGINE"
    "$PANDOC" "$REPORT" -o "$PDF" \
        --pdf-engine="$ENGINE" \
        -V geometry:margin=2cm \
        -V fontsize=10pt \
        -V colorlinks=true
    [ -f "$PDF" ] && echo "wrote $PDF" && exit 0
fi

echo "No LaTeX engine found; rendering via HTML + headless browser."
SELF="--embed-resources --standalone"
"$PANDOC" --version | head -n 1
if ! "$PANDOC" "$REPORT" -o "$HTML" $SELF --css="$CSS" --metadata pagetitle="CS-401 Semester Project Report" 2>/dev/null; then
    "$PANDOC" "$REPORT" -o "$HTML" --self-contained --standalone --css="$CSS" \
        --metadata pagetitle="CS-401 Semester Project Report" || exit 1
fi

BROWSER=""
for cand in \
    "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" \
    "/c/Program Files/Microsoft/Edge/Application/msedge.exe" \
    "/c/Program Files/Google/Chrome/Application/chrome.exe"; do
    if [ -x "$cand" ]; then
        BROWSER="$cand"
        break
    fi
done

if [ -z "$BROWSER" ]; then
    echo "No Edge/Chrome found. Open $HTML in a browser and print to PDF." >&2
    exit 1
fi

ABS_HTML="$ROOT/report/report.html"
OUT_PDF="$ROOT/report/report.pdf"
WIN_HTML="$(cygpath -m "$ABS_HTML" 2>/dev/null || echo "$ABS_HTML")"
WIN_HTML="${WIN_HTML// /%20}"
"$BROWSER" --headless=new --disable-gpu --no-pdf-header-footer \
    --print-to-pdf="$OUT_PDF" "file:///$WIN_HTML" 2>/dev/null || {
    "$BROWSER" --headless --disable-gpu --no-pdf-header-footer \
        --print-to-pdf="$OUT_PDF" "file:///$WIN_HTML" || exit 1
}

if [ -f "$OUT_PDF" ]; then
    echo "wrote $OUT_PDF ($(wc -c < "$OUT_PDF") bytes)"
else
    echo "PDF generation failed; the Markdown report and $HTML are ready." >&2
    exit 1
fi
