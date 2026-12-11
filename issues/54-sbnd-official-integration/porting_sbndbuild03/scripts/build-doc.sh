#!/bin/bash
# Issue 54: build the integration status/plan PDF from ../doc/integration.tex.
set -e
cd "$(dirname "$0")/../doc"
for i in 1 2; do pdflatex -interaction=nonstopmode -halt-on-error integration.tex > build.log || { tail -30 build.log; exit 1; }; done
grep -E "Warning|undefined|Overfull" build.log | grep -v "Font shape" | head -20 || true
echo "built $(pwd)/integration.pdf ($(pdfinfo integration.pdf 2>/dev/null | awk '/^Pages/{print $2}') pages)"
