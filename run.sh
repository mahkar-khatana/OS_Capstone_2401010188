#!/usr/bin/env bash
# run.sh - Launcher for OSRM Suite.
# Checks the environment, validates the dataset, then starts the menu.
#
# Usage:
#   ./run.sh                  run with the built-in sample dataset
#   ./run.sh path/to/file     run with your own dataset
#   ./run.sh --real           collect real system data first, then run with it
#   ./run.sh --report         compare all algorithms on 3 datasets (tables, CSV, charts)
#   ./run.sh --test           run all automated tests
#   ./run.sh --help           show this help

cd "$(dirname "$0")" || exit 1

log() { printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >> logs/activity.log; }

usage() {
    awk 'NR>1 && /^#/ { sub(/^# ?/, ""); print; next } NR>1 { exit }' "$0"
}

mkdir -p logs results charts

check_python() {
    echo "==> Checking environment"
    if ! command -v python3 >/dev/null 2>&1; then
        echo "[ERROR] python3 is not installed. Install Python 3.7 or newer."
        log ERROR "run.sh: python3 not found"
        exit 1
    fi
    if ! python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 7) else 1)'; then
        echo "[ERROR] Python 3.7 or newer is required."
        log ERROR "run.sh: Python version too old"
        exit 1
    fi
    echo "    Python: $(python3 --version 2>&1)"
}

case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    --test)    exec bash run_tests.sh ;;
    --report)  check_python
               log INFO "run.sh: generating comparison report"
               exec python3 src/reporter.py ;;
    --real)    bash collect_data.sh || exit 1
               DATASET="data/real_system.json" ;;
    "")        DATASET="data/sample.json" ;;
    *)         DATASET="$1" ;;
esac

check_python

if [ ! -f "$DATASET" ]; then
    echo "[ERROR] Dataset not found: $DATASET"
    log ERROR "run.sh: dataset not found: $DATASET"
    exit 1
fi

echo "==> Validating dataset: $DATASET"
if ! python3 src/data_loader.py "$DATASET"; then
    log ERROR "run.sh: dataset failed validation: $DATASET"
    exit 1
fi

log INFO "run.sh: launching application with $DATASET"
echo "==> Starting OSRM Suite"
exec python3 src/main.py "$DATASET"
