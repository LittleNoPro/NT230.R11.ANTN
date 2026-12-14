#!/usr/bin/env bash
# Compile all submission PDFs and let LaTeX settle cross-references.
set -euo pipefail
cd "$(dirname "$0")"

rerun='Label\(s\) may have changed|Rerun to get cross-references right|Please rerun LaTeX'
for document in main extended slides; do
  pdflatex -recorder -interaction=nonstopmode -halt-on-error "$document" > "$document.build.log"
  if [[ "$document" != slides ]]; then
    bibtex "$document" >> "$document.build.log"
    if grep -E '^Warning--|error message' "$document.blg"; then
      exit 1
    fi
  fi
  for pass in 1 2 3 4 5; do
    pdflatex -recorder -interaction=nonstopmode -halt-on-error "$document" >> "$document.build.log"
    if ! grep -Eq "$rerun" "$document.log"; then
      break
    fi
  done
  if grep -E 'Overfull|undefined|LaTeX Warning|Package .* Warning' "$document.log"; then
    exit 1
  fi
done

python3 ../src/check_report_layout.py
