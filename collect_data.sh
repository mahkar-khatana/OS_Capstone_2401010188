#!/usr/bin/env bash
# collect_data.sh - Builds a dataset from this computer's REAL system data,
# so the simulators can run on real processes, memory and files.
#
# How real data is mapped:
#   CPU      5 real processes from `ps` (spread across the list).
#            burst    = resident memory (MB) / 10, limited to 2-15
#            priority = rank of the real scheduler priority (1 = highest)
#            time_quantum = 2 + system load average (limited to 2-5)
#   Memory   frames = free memory pages / 50000 (limited to 3-5)
#            reference string = PID mod 8 of the first 20 running processes
#   Disk     requests = inode number mod 200 of files in your home folder
#   Deadlock the Banker's matrices have no real OS equivalent, so the
#            standard sample matrices are reused.
#
# Usage: ./collect_data.sh [output_file]     (default: data/real_system.json)

cd "$(dirname "$0")" || exit 1
OUT="${1:-data/real_system.json}"
OS="$(uname)"
mkdir -p "$(dirname "$OUT")" logs

log() { printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" >> logs/activity.log; }

echo "==> Collecting real system data ($OS)"

# ---- CPU: five processes spread across the process list ----
PROCS=$(ps -Ao pid=,pri=,rss= 2>/dev/null | awk 'NF==3 && $3>0' | sort -n | awk '
    { a[NR] = $0 }
    END {
        n = NR; if (n == 0) exit
        step = int(n / 5); if (step < 1) step = 1
        c = 0
        for (i = 1; i <= n && c < 5; i += step) { print a[i]; c++ }
    }')
COUNT=$(printf '%s\n' "$PROCS" | grep -c .)
if [ "$COUNT" -lt 3 ]; then
    echo "[ERROR] Could not read enough running processes with ps."
    log ERROR "collect_data.sh: not enough processes from ps"
    exit 1
fi

PROC_JSON=$(printf '%s\n' "$PROCS" | awk '
    { pid[NR] = $1; pri[NR] = $2; rss[NR] = $3 }
    END {
        for (i = 1; i <= NR; i++) {
            rank = 1
            for (j = 1; j <= NR; j++)
                if (pri[j] > pri[i] || (pri[j] == pri[i] && j < i)) rank++
            burst = int(rss[i] / 1024 / 10)
            if (burst < 2) burst = 2
            if (burst > 15) burst = 15
            printf "      {\"pid\": \"P%s\", \"arrival\": %d, \"burst\": %d, \"priority\": %d}%s\n",
                   pid[i], i - 1, burst, rank, (i < NR ? "," : "")
        }
    }')

LOAD=$(uptime | sed 's/.*load averages*: *//' | awk '{gsub(/,/, ""); print $1}')
QUANTUM=$(awk -v l="${LOAD:-0}" 'BEGIN { q = 2 + int(l); if (q > 5) q = 5; print q }')

# ---- Memory: frames from free memory, references from real PIDs ----
if [ "$OS" = "Darwin" ]; then
    FREE=$(vm_stat 2>/dev/null | awk '/Pages free/ { gsub(/\./, "", $3); print $3 }')
else
    FREE=$(awk '/MemFree/ { print int($2 / 4) }' /proc/meminfo 2>/dev/null)
fi
FREE="${FREE:-0}"
FRAMES=$(awk -v f="$FREE" 'BEGIN { n = int(f / 50000); if (n < 3) n = 3; if (n > 5) n = 5; print n }')
REFS=$(ps -Ao pid= 2>/dev/null | head -20 | awk '{ printf "%s%d", (NR > 1 ? ", " : ""), $1 % 8 }')

# ---- Disk: inode numbers of real files in the home folder ----
REQS=$(ls -i "$HOME" 2>/dev/null | head -8 | awk '{ printf "%s%d", (c++ ? ", " : ""), $1 % 200 }')
if [ "$(printf '%s' "$REQS" | tr ',' '\n' | grep -c .)" -lt 3 ]; then
    REQS="98, 183, 37, 122, 14, 124, 65, 67"      # fallback if home folder is unreadable
fi

cat > "$OUT" << JSON
{
  "name": "real_system",
  "description": "Dataset built from real system data by collect_data.sh",
  "cpu": {
    "time_quantum": $QUANTUM,
    "processes": [
$PROC_JSON
    ]
  },
  "memory": {
    "frames": $FRAMES,
    "reference_string": [$REFS]
  },
  "deadlock": {
    "available": [3, 3, 2],
    "max": [[7, 5, 3], [3, 2, 2], [9, 0, 2], [2, 2, 2], [4, 3, 3]],
    "allocation": [[0, 1, 0], [2, 0, 0], [3, 0, 2], [2, 1, 1], [0, 0, 2]]
  },
  "disk": {
    "cylinders": 200,
    "head": 100,
    "requests": [$REQS]
  }
}
JSON

echo "    Load average : ${LOAD:-n/a}  -> time quantum = $QUANTUM"
echo "    Free pages   : $FREE  -> frames = $FRAMES"
echo "    Processes    : $COUNT real processes read with ps"
echo "    Disk requests: $REQS"
echo "==> Validating $OUT"
if python3 src/data_loader.py "$OUT"; then
    log INFO "collect_data.sh: created $OUT from real system data"
    echo "==> Done. Run it with:  ./run.sh $OUT"
else
    log ERROR "collect_data.sh: generated dataset failed validation"
    exit 1
fi
