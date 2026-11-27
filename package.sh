#!/usr/bin/env bash
# package.sh - Prepares the project for submission.
# 1. runs all tests and saves the result
# 2. generates the comparison report (tables, CSV, charts)
# 3. saves output traces of every module and the menu
# 4. bundles everything into submission/osrm-suite-submission.zip
#
# Usage: ./package.sh

cd "$(dirname "$0")" || exit 1
mkdir -p logs results charts traces submission

echo "==> Step 1/4: running tests"
bash run_tests.sh > traces/test_results.txt 2>&1
TEST_STATUS=$?
tail -1 traces/test_results.txt

echo "==> Step 2/4: generating comparison report"
python3 src/reporter.py > traces/report_trace.txt 2>&1
echo "    results/comparison.csv, results/summary.txt, charts/*.png"

echo "==> Step 3/4: saving output traces"
for m in cpu memory deadlock disk; do
    python3 "src/$m.py" > "traces/${m}_trace.txt" 2>&1
    echo "    traces/${m}_trace.txt"
done
printf '5\n6\n' | python3 src/main.py data/sample.json > traces/menu_summary_trace.txt 2>&1
echo "    traces/menu_summary_trace.txt"

echo "==> Step 4/4: creating the submission archive"
STAGE="$(mktemp -d)"
mkdir -p "$STAGE/osrm-suite"
find . \( -path ./submission -o -name __pycache__ -o -name .git -o -name .DS_Store \) -prune \
    -o -type f -print | tar -cf - -T - | (cd "$STAGE/osrm-suite" && tar -xf -)

ARCHIVE="submission/osrm-suite-submission.zip"
rm -f "$ARCHIVE"
if command -v zip >/dev/null 2>&1; then
    (cd "$STAGE" && zip -rq "$OLDPWD/$ARCHIVE" osrm-suite)
else
    ARCHIVE="submission/osrm-suite-submission.tar.gz"
    tar -czf "$ARCHIVE" -C "$STAGE" osrm-suite
fi
rm -rf "$STAGE"

echo "==> Created $ARCHIVE"
if [ "$TEST_STATUS" -ne 0 ]; then
    echo "[WARNING] Some tests failed - see traces/test_results.txt"
    exit 1
fi
