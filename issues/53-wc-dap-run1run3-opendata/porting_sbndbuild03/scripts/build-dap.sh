#!/bin/bash
# Issue 53: build the DAP PDF. Sources live in ../dap/ (kept out of git: SBND-internal figures).
# Figures are copied from the authors' areas; see dap/figures/SOURCES.txt.
set -e
cd "$(dirname "$0")/../dap"
for i in 1 2; do pdflatex -interaction=nonstopmode -halt-on-error dap.tex > build.log || { tail -30 build.log; exit 1; }; done
grep -E "Warning|undefined" build.log | grep -v "Font shape" | head -20 || true
echo "built $(pwd)/dap.pdf ($(pdfinfo dap.pdf 2>/dev/null | awk '/^Pages/{print $2}') pages)"
