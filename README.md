# OS Resource Management Suite (OSRM Suite)

An integrated **Python and Bash** application that simulates four major
operating-system resource-management functions and compares the algorithms
used in each, with tables, CSV output and labelled charts.

**Course:** Operating Systems Lab (ENSP355), B.Tech. CSE Core (Section-A)
**Author:** Mahkar Khatana, Roll No. 2401010188
**Submitted to:** Mrs. Suman Punia

## What it does

| Module | Algorithms | Metrics |
|---|---|---|
| CPU scheduling | FCFS, SJF, Round Robin, Priority | waiting, turnaround and response time, throughput |
| Memory management | FIFO, LRU, Optimal page replacement | page faults, hit ratio |
| Deadlock handling | Banker's algorithm (safety check and request handling) | safe/unsafe state, safe sequence, granted/denied requests |
| Disk scheduling | FCFS, SSTF, SCAN, C-SCAN | total head movement, average seek |

All modules read **one common JSON dataset**, follow one common interface
(`OSModule` in `src/base.py`) and run from a single menu. The comparison report
runs every algorithm on three datasets and produces tables, a CSV file and charts.

## Requirements

- Python 3.7 or newer (`python3 --version`)
- Bash (macOS Terminal or Linux)
- `matplotlib` for the charts only: `pip3 install matplotlib`
  (everything else works without it; the report prints a warning and skips charts)

## Quick start

```bash
chmod +x *.sh              # once, so the scripts can run
./run.sh                   # start the menu with the sample dataset
```

Other ways to run:

| Command | What it does |
|---|---|
| `./run.sh` | Checks the environment, validates the dataset, starts the menu |
| `./run.sh data/dataset_b.json` | Runs the menu on another dataset |
| `./run.sh --real` | Builds a dataset from this computer's real system data, then runs the menu |
| `./run.sh --report` | Compares all algorithms on 3 datasets: tables, CSV and charts |
| `./run.sh --test` | Runs all automated tests |
| `./package.sh` | Runs tests, report and traces, then builds `submission/osrm-suite-submission.zip` |
| `python3 src/cpu.py` (or `memory.py`, `deadlock.py`, `disk.py`) | Runs one module directly |

## Menu

```
1. CPU Scheduling          run one algorithm or all of them
2. Memory Management       step-by-step frame table, faults, hit ratio
3. Deadlock Handling       safety check, demo requests, custom request
4. Disk Scheduling         service order, head path, total movement
5. Summary of all modules  key metric of every algorithm in one view
6. Exit
```

Invalid input never crashes the program: an error message is shown, the
problem is written to `logs/activity.log`, and the menu continues.

## Project structure

```
osrm-suite/
  run.sh  collect_data.sh  run_tests.sh  package.sh   Bash scripts
  src/
    main.py        menu
    cpu.py         CPU scheduling
    memory.py      page replacement
    deadlock.py    Banker's algorithm
    disk.py        disk scheduling
    reporter.py    comparison tables, CSV, charts
    data_loader.py dataset loading and validation
    base.py        common module interface
    logger.py      activity log
  data/            sample.json, dataset_b.json, dataset_c.json
  tests/           test_osrm.py (48 test cases), inputs/ (valid, invalid, boundary files)
  results/         comparison.csv, summary.txt
  charts/          bar charts (PNG)
  traces/          saved output of every module and of the test run
  logs/            activity.log (created when the program runs)
  docs/            DESIGN.md and the project report
```

## Datasets

| Dataset | Description |
|---|---|
| `sample.json` | Classic textbook workload: 4 processes, 3 frames, 8 disk requests, safe Banker's state |
| `dataset_b.json` | Medium workload: 6 processes, 4 frames, Belady reference string, safe state |
| `dataset_c.json` | Heavy workload: 8 processes with very different bursts, 5 frames, **unsafe** Banker's state |

Dataset format (JSON):

```
cpu:      time_quantum, processes[{pid, arrival, burst, priority}]
memory:   frames, reference_string[]
deadlock: available[], max[][], allocation[][]
disk:     cylinders, head, requests[]
```

## Sample results (sample.json)

| | | | | |
|---|---|---|---|---|
| **CPU avg waiting** | FCFS 8.75 | SJF 7.75 | Round Robin 13.50 | Priority 10.00 |
| **Page faults** (3 frames) | FIFO 15 | LRU 12 | Optimal 9 | |
| **Head movement** | FCFS 640 | SSTF 236 | SCAN 331 | C-SCAN 382 |
| **Banker's state** | SAFE: P1, P3, P4, P0, P2 | | | |

Full tables for all three datasets are in `results/summary.txt` and
`results/comparison.csv`; the charts are in `charts/`.

## Real system data

`./collect_data.sh` builds `data/real_system.json` from the computer it runs on:
five real processes from `ps` (burst from memory use, priority from the real
priority), time quantum from the load average, frame count from free memory,
page references from process IDs, and disk requests from file inode numbers.
The Banker's matrices have no real equivalent, so the sample matrices are reused.

## Testing

`./run_tests.sh` runs 73 checks: program output checks, file-based valid, invalid
and boundary inputs, and 48 test cases in `tests/test_osrm.py` covering the
loader, every algorithm, the Banker's algorithm, the menu and the log file.
The exit code is non-zero if anything fails.

## Assumptions and limitations

- SJF and Priority scheduling are non-preemptive; a lower priority number means higher priority.
- Round Robin puts newly arrived processes in the queue before a preempted process.
- SCAN and C-SCAN start by moving toward higher cylinders. C-SCAN's return jump from the last cylinder to cylinder 0 is counted in the total.
- The project is a simulation. It does not change the real operating system.
- Demo Banker's requests are fixed in `src/deadlock.py`; the menu also accepts custom requests (checked against the starting state).

Screenshots- <img width="1440" height="900" alt="Screenshot 2026-11-27 at 2 59 32 PM" src="https://github.com/user-attachments/assets/4efaef21-da3c-468a-8d2a-0d1377a393c4" />
<img width="1440" height="900" alt="Screenshot 2026-11-27 at 2 59 37 PM" src="https://github.com/user-attachments/assets/39da1dbb-4bd4-4e9b-a86a-f92307d9aae6" />
<img width="1440" height="900" alt="Screenshot 2026-11-27 at 2 59 38 PM" src="https://github.com/user-attachments/assets/59bb3f86-3769-4b9e-90d8-ca1fab09455e" />
<img width="1440" height="900" alt="Screenshot 2026-11-27 at 2 59 48 PM" src="https://github.com/user-attachments/assets/ee61ae2f-6db0-4d85-8ea6-23fcd6114549" />
<img width="1440" height="900" alt="Screenshot 2026-11-27 at 2 59 49 PM" src="https://github.com/user-attachments/assets/288db7b2-120f-4854-bd05-b1315046581b" />
