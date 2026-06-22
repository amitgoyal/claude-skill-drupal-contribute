#!/usr/bin/env bash
# Check (and optionally fix) Drupal coding standards inside DDEV.
#
# Usage:
#   ./check-cs.sh path/to/file.php [path/to/file2.php ...]
#   ./check-cs.sh --fix path/to/file.php
#
# Options:
#   --fix    Run phpcbf to auto-fix violations before reporting remaining errors

set -e

FIX=0
FILES=()

for arg in "$@"; do
  if [[ "$arg" == "--fix" ]]; then
    FIX=1
  else
    FILES+=("$arg")
  fi
done

if [[ ${#FILES[@]} -eq 0 ]]; then
  echo "Usage: $0 [--fix] <file1.php> [file2.php ...]"
  exit 1
fi

FILE_LIST="${FILES[*]}"

if [[ "$FIX" -eq 1 ]]; then
  echo "==> Running phpcbf (auto-fix)..."
  ddev exec "php vendor/bin/phpcbf --standard=Drupal,DrupalPractice $FILE_LIST" || true
  echo ""
fi

echo "==> Running phpcs (check)..."
ddev exec "php vendor/bin/phpcs --standard=Drupal,DrupalPractice $FILE_LIST"
