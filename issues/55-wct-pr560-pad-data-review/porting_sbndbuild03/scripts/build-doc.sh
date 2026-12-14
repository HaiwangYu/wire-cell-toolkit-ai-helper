#!/bin/bash
# Issue 55: build the review PDF from ../doc/pr560-review.tex.
set -e
cd "$(dirname "$0")/../doc"
for i in 1 2; do pdflatex -interaction=nonstopmode -halt-on-error pr560-review.tex > build.log || { tail -30 build.log; exit 1; }; done
grep -E "Warning|undefined|Overfull" build.log | grep -v "Font shape" | head -20 || true
echo "built $(pwd)/pr560-review.pdf ($(pdfinfo pr560-review.pdf 2>/dev/null | awk '/^Pages/{print $2}') pages)"
