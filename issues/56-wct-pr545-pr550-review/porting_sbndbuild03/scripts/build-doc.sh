#!/bin/bash
# Issue 56: build the review PDF from ../doc/pr545-pr550-review.tex.
set -e
cd "$(dirname "$0")/../doc"; N=pr545-pr550-review
for i in 1 2; do pdflatex -interaction=nonstopmode -halt-on-error $N.tex > build.log || { tail -30 build.log; exit 1; }; done
grep -E "Warning|undefined|Overfull" build.log | grep -v "Font shape" | head -20 || true
echo "built $(pwd)/$N.pdf ($(pdfinfo $N.pdf 2>/dev/null | awk '/^Pages/{print $2}') pages)"
