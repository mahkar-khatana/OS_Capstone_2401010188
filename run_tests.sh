#!/usr/bin/env bash
# run_tests.sh - Runs every automated check and prints PASS/FAIL.
#   Part 1: command-line checks of the Python programs
#   Part 2: file-based valid, invalid and boundary input tests
#   Part 3: the Python test cases in tests/test_osrm.py
# Exit code is 0 only if everything passes.

cd "$(dirname "$0")" || exit 1
mkdir -p logs
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0

check() {                       # check "description" exit_code
    if [ "$2" -eq 0 ]; then echo "  PASS  $1"; PASS=$((PASS + 1))
    else echo "  FAIL  $1"; FAIL=$((FAIL + 1)); fi
}
has() { printf '%s' "$1" | grep -qF "$2"; }     # has "text" "needle"

echo "=== OSRM Suite - Test Run ($(date '+%Y-%m-%d %H:%M:%S')) ==="

echo; echo "[Part 1: Program output checks]"
OUT=$(python3 src/data_loader.py data/sample.json 2>&1)
has "$OUT" "loaded successfully"; check "Valid dataset is accepted" $?

OUT=$(python3 src/cpu.py 2>&1)
has "$OUT" "Avg waiting = 8.75";  check "CPU FCFS average waiting = 8.75" $?
has "$OUT" "Avg waiting = 7.75";  check "CPU SJF average waiting = 7.75" $?
has "$OUT" "Avg waiting = 13.50"; check "CPU Round Robin average waiting = 13.50" $?
has "$OUT" "Avg waiting = 10.00"; check "CPU Priority average waiting = 10.00" $?

OUT=$(python3 src/memory.py 2>&1)
has "$OUT" "Page faults = 15"; check "Memory FIFO = 15 page faults" $?
has "$OUT" "Page faults = 12"; check "Memory LRU = 12 page faults" $?
has "$OUT" "Page faults = 9";  check "Memory Optimal = 9 page faults" $?

OUT=$(python3 src/deadlock.py 2>&1)
has "$OUT" "P1 -> P3 -> P4 -> P0 -> P2"; check "Deadlock: safe sequence found" $?
has "$OUT" "Granted = 1 | Denied = 3";   check "Deadlock: demo requests, 1 granted and 3 denied" $?

OUT=$(python3 src/disk.py 2>&1)
has "$OUT" "Total head movement = 640"; check "Disk FCFS = 640" $?
has "$OUT" "Total head movement = 236"; check "Disk SSTF = 236" $?
has "$OUT" "Total head movement = 331"; check "Disk SCAN = 331" $?
has "$OUT" "Total head movement = 382"; check "Disk C-SCAN = 382" $?

OUT=$(printf 'abc\n6\n' | python3 src/main.py data/sample.json 2>&1)
has "$OUT" "Invalid choice"; check "Menu: invalid input is handled" $?
has "$OUT" "Goodbye";        check "Menu: exits cleanly" $?

echo; echo "[Part 2: Input file tests]"
for f in tests/inputs/invalid_*.json; do
    python3 src/data_loader.py "$f" > /dev/null 2>&1; [ $? -eq 1 ]
    check "Rejected: $(basename "$f")" $?
done
python3 src/data_loader.py "$TMP/does_not_exist.json" > /dev/null 2>&1; [ $? -eq 1 ]
check "Rejected: missing file" $?
for f in tests/inputs/boundary_*.json; do
    python3 src/reporter.py --no-files "$f" > /dev/null 2>&1
    check "Accepted and run by every module: $(basename "$f")" $?
done

echo; echo "[Part 3: Python test cases]"
PYOUT=$(python3 tests/test_osrm.py 2>&1)
printf '%s\n' "$PYOUT"
P=$(printf '%s' "$PYOUT" | sed -n 's/.*Passed: \([0-9]*\) | Failed: \([0-9]*\).*/\1/p')
F=$(printf '%s' "$PYOUT" | sed -n 's/.*Passed: \([0-9]*\) | Failed: \([0-9]*\).*/\2/p')
PASS=$((PASS + ${P:-0})); FAIL=$((FAIL + ${F:-1}))

echo; echo "Result: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
