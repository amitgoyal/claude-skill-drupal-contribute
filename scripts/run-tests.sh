#!/usr/bin/env bash
# Run Drupal PHPUnit tests inside DDEV.
#
# Usage:
#   ./run-tests.sh path/to/TestClass.php
#   ./run-tests.sh path/to/TestClass.php testMethodName
#
# Examples:
#   ./run-tests.sh core/modules/block/tests/src/Kernel/BlockViewBuilderTest.php
#   ./run-tests.sh core/modules/block/tests/src/Kernel/BlockViewBuilderTest.php testAttributesPulledUpWithoutTypeOrTheme

set -e

TEST_FILE="${1:?Usage: $0 <path/to/TestFile.php> [methodFilter]}"
METHOD_FILTER="${2:-}"

FILTER_ARG=""
if [[ -n "$METHOD_FILTER" ]]; then
  FILTER_ARG="--filter $METHOD_FILTER"
fi

ddev exec \
  "SIMPLETEST_DB='mysql://db:db@db/db' \
   SIMPLETEST_BASE_URL='https://drupal-core.ddev.site' \
   php vendor/bin/phpunit \
   -c core/phpunit.xml.dist \
   $TEST_FILE \
   $FILTER_ARG"
