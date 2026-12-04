# Beginner's Guide - Hamza Tahir (4962-FOC/BSCS/F23-B)

**Course:** CS-401 Parallel and Distributed Computing
**Instructor:** Dr. Tariq Sadad
**Project:** Parallel and Distributed Student Result Analysis System
**Partner:** Sajidullah Khan (4995-FOC/BSCS/F23-B)
**Deadline:** 18 December 2026

This guide is written for you, Hamza. It assumes you remember almost nothing
from Operating Systems or Computer Organization, and it rebuilds every idea you
need from zero. It is not a summary. It is a workbook: read one section, run the
commands, write two sentences in your own notes, then move on. If you do that,
you will be able to explain your parts and the whole system in viva.

You own the easier half of the work, but "easier" does not mean "smaller". You
own the foundation: the environment, the data, the reader, the sequential
baseline, the output format, the OpenMP version, the correctness script, the
benchmarks, the graphs, the README and the first draft of the report. Everything
Sajidullah builds depends on the files you understand. If your foundation is
wrong, every parallel version is wrong in the same way.

---

## 1. Who you are and what you own

### 1.1 What you own

| Area | Files / targets | What "own" means |
|---|---|---|
| Environment | MSYS2 UCRT64, GCC, OpenMP, MS-MPI (Windows) or Open MPI (Linux) | You can build the project from a clean shell and explain any error message |
| Dataset generator | `src/gen_students.c`, `make gen`, `make datasets-*` | You explain the fixed seed, the xorshift generator, the 1% absent rule, and why the generator must not be edited |
| CSV reader | `src/common.h`, `src/common.c` | You can trace one line of CSV from `fread()` to `rolls[]` and `marks[]` |
| Statistics basics | `src/stats.h`, `src/stats.c` | You explain every field of `stats_t`, the `long long` sums, the location code, and `stats_add_row()` |
| Sequential version | `src/sequential.c` | You explain one-pass analysis and the two timers |
| Output format | `src/output.h`, `src/output.c` | You can reproduce the exact nine output lines from memory |
| OpenMP basics | `src/openmp.c` | You explain `parallel`, `for`, `reduction`, per-thread blocks, padding and merge |
| Correctness | `scripts/check_correctness.sh` | You run it, read a failure diff, and explain why only the time line is stripped |
| Benchmarks | `scripts/run_benchmarks.sh`, `scripts/summarize_results.py` | You explain raw CSV vs medians, speedup and efficiency |
| Graphs | `scripts/make_plots.py`, `results/graphs/*.png` | You explain what each of the four graphs shows |
| Machine info | `scripts/machine_info.sh` | You collect and quote the machine specification |
| Documentation | `README.md`, first draft of `report/report.md` | You can explain the layout and the measured tables |
| Viva | Sequential, OpenMP, reader, output, scripts, high-level MPI/hybrid | You answer confidently and hand deep MPI details to Sajidullah without panicking |

### 1.2 What Sajidullah owns

Sajidullah owns the difficult parts: the MPI architecture, `MPI_Scatterv` counts
and displacements, uneven division, `MPI_MAXLOC`/`MPI_MINLOC`, the MPI Top-10
gather and merge, the hybrid design, `MPI_Init_thread` and
`MPI_THREAD_FUNNELED`, master-thread-only MPI calls, MPI timing with barriers,
Amdahl's law and the deeper performance analysis. You still have to understand
those parts at the level described in Section 9, because the instructor may ask
either of you anything.

### 1.3 The rule you must not break

After **any** code change, run:

```bash
make all
DATASETS="small medium" bash scripts/check_correctness.sh
```

If you change a shared file (`common.c`, `stats.c`, `output.c`), you have
changed all four versions at once. A mistake there is not a "small bug"; it is a
wrong answer in every version. The correctness script is your seat belt.

---

## 2. The whole project story in simple language

### 2.1 The story

Imagine the university gives you one enormous CSV file. Each line is one
student:

```text
roll_no,S1,S2,S3,S4,S5
1,67,45,89,72,55
2,38,71,64,50,49
3,91,88,95,79,84
```

There are 100,000 lines in `small.csv`, 1,000,000 in `medium.csv`, and
10,000,000 in `large.csv`. You must answer eight questions about the whole file:

1. How many students are there?
2. What is the average of all marks?
3. Which single mark is the highest, and who got it in which subject?
4. Which single mark is the lowest, and who got it in which subject?
5. How many students passed all five subjects, and how many failed?
6. What is the average of each subject?
7. What percentage passed each subject?
8. Who are the top ten students by total marks?

A single CPU core can answer these questions by walking the file once. That is
the **sequential** version. It is correct but slow on 10,000,000 students.

The project asks for three faster versions that must produce **exactly** the
same answer:

- **OpenMP**: one process, several threads, all sharing the same memory. The
  threads split the rows, each keeps partial answers, and the partial answers
  are combined. This is **shared-memory** parallelism.
- **MPI**: several processes, each with its own private memory. Rank 0 reads the
  file and sends each rank a slice of the rows. Each rank computes partial
  answers, and the partial answers are combined with messages. This is
  **distributed-memory** parallelism.
- **Hybrid**: several MPI processes, and each process uses several OpenMP
  threads. This is how real clusters are programmed: one process per node or
  socket, threads inside the node.

### 2.2 One run, step by step

Every version follows the same five stages:

```text
1. READ       file -> memory (dataset_load)
2. SPLIT      decide who analyses which rows
              (one thread range, or rank slices, or both)
3. ANALYSE    walk the rows and accumulate partial statistics
4. COMBINE    merge partial statistics into one final statistics struct
5. PRINT      nine deterministic lines + one stderr TIMING line
```

The stopwatch is split in two:

- **read time** = stage 1, plus distribution in MPI/hybrid;
- **analysis time** = stages 2-4 (and the MPI collectives);
- **total time** = read + analysis.

Speedup is computed from **analysis time**, because that is the part the project
parallelises. But the report also discusses total time, because reading a 238 MB
file on one thread becomes the real limit.

### 2.3 Why four versions instead of one fast version?

Because the course is about *models*, not only about speed. The same problem is
solved with shared memory (OpenMP), distributed memory (MPI), and a combination
(hybrid). Comparing them on one machine teaches you:

- shared memory is simpler and has no message cost;
- distributed memory has explicit data distribution and communication cost;
- a hybrid design only pays off when a node has many cores and the cluster has
  many nodes;
- speedup is limited by serial parts (Amdahl's law) and by the memory hierarchy.

---

## 3. Course concepts you need, rebuilt from zero

### 3.1 Program, process, thread

A **program** is a file on disk (`bin/seq.exe`). A **process** is a running copy
of that program with its own memory, file descriptors and process ID. A
**thread** is an execution stream inside a process. Threads of one process share
the same memory; processes do not.

- OpenMP creates threads inside one process. If one thread writes a variable and
  another reads it without synchronisation, that is a **race condition**.
- MPI creates processes. They cannot see each other's variables; they must send
  messages. That is slower per interaction but works across machines.

### 3.2 Shared memory vs distributed memory

| | Shared memory | Distributed memory |
|---|---|---|
| Example | OpenMP | MPI |
| Memory | one address space | private address space per rank |
| Communication | read/write a variable | `MPI_Send`/`MPI_Recv` or collectives |
| Cost of communication | nanoseconds (cache) | microseconds (copy + network/shm) |
| Failure mode | race conditions, false sharing | deadlock, wrong counts/displacements |
| Scaling | one machine | many machines |

The hybrid version combines them: MPI between processes, OpenMP inside each
process.

### 3.3 Fork-join

OpenMP uses the **fork-join** model. The program starts with one thread (the
master). At `#pragma omp parallel`, the master **forks** a team of threads. At
the end of the block, the threads **join** and only the master continues.

```text
master ----+---- parallel region ----+---- master continues
           |  T0  T1  T2  T3        |
           +-------------------------+
```

Everything before the region and after it is serial. That serial part is part
of why speedup is not perfect.

### 3.4 Race condition

A race condition happens when two threads access the same memory location, at
least one writes, and there is no synchronisation. The result depends on timing.

Bad:

```c
long long total = 0;
#pragma omp parallel for
for (int i = 0; i < n; i++)
    total += marks[i];        /* RACE: read-modify-write is not atomic */
```

Two threads can read the same old value, both add, and one update is lost. The
answer is smaller than the true sum and changes between runs.

Good (what this project does):

```c
long long total = 0;
#pragma omp parallel for reduction(+:total)
for (int i = 0; i < n; i++)
    total += marks[i];        /* each thread has a private copy; merged at the end */
```

### 3.5 Reduction

A **reduction** is a parallel combine operation: each thread accumulates a
private partial value, then the runtime combines the partial values with an
operator (`+`, `max`, `min`, ...). `reduction(+:total)` means "give every thread
a private `total` initialised to 0, let it add, then sum the private copies into
the shared `total` at the end". No lock is needed inside the loop.

This project uses one reduction list with fourteen variables: students, total
sum, five subject sums, five subject pass counts, passed and failed.

### 3.6 Cache line and false sharing

A **cache line** is the unit of data transfer between main memory and cache,
typically 64 bytes. Cores do not exchange individual bytes; they exchange whole
lines, and a write invalidates the line in other cores' caches.

**False sharing** happens when two threads write to *different* variables that
happen to be in the *same* cache line. There is no data race, but the line
bounces between cores and performance collapses.

```c
long long counters[8];       /* counters[0] and counters[1] share a line */
counters[tid]++;             /* thread 0 and thread 1 fight over the line */
```

Fix: pad each thread's data to a whole number of cache lines:

```c
typedef struct {
    stats_t agg;
    unsigned char pad[64 - (sizeof(stats_t) % 64)];
} padded_stats_t;            /* 208 + 48 = 256 bytes = 4 lines */
```

The microbenchmark in `experiments/false_sharing.c` shows the effect: with 8
threads the packed version is 4.5× slower than the padded version (see
Section 11.4).

### 3.7 Rank, size, communicator

- **rank**: the unique number of a process inside a communicator, from 0 to
  size−1. Rank 0 is usually the coordinator.
- **size**: the number of processes.
- **communicator**: a group of processes that can communicate. This project uses
  `MPI_COMM_WORLD`, which contains all processes started by `mpirun`.

`MPI_Comm_rank(MPI_COMM_WORLD, &rank)` tells you who you are;
`MPI_Comm_size(MPI_COMM_WORLD, &size)` tells you how many you are.

### 3.8 Collective communication

A **collective** is an operation in which all processes of a communicator
participate. The ones used here are:

- **Broadcast**: one process sends the same value to all (`MPI_Bcast` for `n`).
- **Scatter**: one process sends a different slice to each process
  (`MPI_Scatterv` for rolls and marks).
- **Reduce**: all processes contribute a value and one result is computed
  (`MPI_Reduce` with `MPI_SUM`, `MPI_MAX`, `MPI_MAXLOC`, `MPI_MINLOC`).
- **Gather**: every process sends its own block to one process
  (`MPI_Gather` for local Top-10 lists).
- **Barrier**: everyone waits until everyone arrives (`MPI_Barrier`), used
  before starting the analysis timer.

### 3.9 Blocking vs non-blocking

`MPI_Send` and `MPI_Recv` are **blocking**: the call does not return until the
buffer can be reused. `MPI_Isend` and `MPI_Irecv` are **non-blocking**: they
return immediately with a request handle that you later test with `MPI_Wait`.
This project uses only blocking collectives, which is simpler and correct for a
one-shot analysis. You should know the difference, but you do not need to defend
non-blocking code in viva.

### 3.10 Amdahl's law

If a fraction `f` of the work is serial and `1−f` can be parallelised perfectly,
the speedup with `p` workers is:

```text
S(p) = 1 / (f + (1 − f) / p)
```

Even with infinite workers, the maximum speedup is `1/f`. If 10% is serial, the
ceiling is 10×. In this project the "serial fraction" estimated from the
analysis phase is about 5-11%; for the whole program, reading the file is about
71% of total time, so the total-time ceiling is only about 1.4×.

### 3.11 Speedup and efficiency

```text
Speedup     S(p) = T1 / Tp
Efficiency  E(p) = (S(p) / p) × 100%
```

`T1` is the sequential analysis time on the same dataset. `Tp` is the analysis
time with `p` workers. Perfect linear speedup gives `S(p) = p` and `E(p) = 100%`.
Efficiency falls when workers wait, communicate, or fight over memory bandwidth.

---

## 4. Repository map - what to open and in what order

```text
Group-01_ResultAnalysis/
├── README.md                  start here for commands
├── Makefile                   build, generate, test, benchmark, package
├── src/
│   ├── common.h/.c            CSV reader + compact dataset        (yours)
│   ├── stats.h/.c             shared statistics engine            (yours)
│   ├── output.h/.c            exact nine output lines             (yours)
│   ├── sequential.c           baseline                            (yours)
│   ├── openmp.c               shared-memory version               (yours)
│   ├── mpi.c                  distributed-memory version          (Sajidullah)
│   ├── hybrid.c               MPI + OpenMP                        (Sajidullah)
│   └── gen_students.c         supplied generator, do not edit     (yours to run)
├── scripts/
│   ├── lib.sh                 shared helpers for launchers
│   ├── check_correctness.sh   exact diff against sequential       (yours)
│   ├── run_benchmarks.sh      5 runs per configuration            (yours)
│   ├── summarize_results.py   medians, speedup, efficiency        (yours)
│   ├── make_plots.py          four PNG graphs                     (yours)
│   ├── machine_info.sh        CPU/RAM/OS/compiler report          (yours)
│   ├── make_report_pdf.sh     Markdown -> PDF
│   ├── package.sh             ZIP without datasets
│   └── setup_colab.sh         Colab dependencies
├── experiments/
│   └── false_sharing.c        padded vs packed counters           (yours)
├── data/                      generated CSV files (never submitted)
├── bin/                       generated executables (never submitted)
├── results/
│   ├── raw_timings.csv        every run
│   ├── summary.csv            medians
│   ├── tables/                one Markdown table per dataset
│   ├── graphs/                four PNG files
│   ├── correctness/           .out, .err and .diff logs
│   └── machine_info.txt
├── report/                    report.md, report.pdf, diagram, CSS
└── docs/                      overview, mapping, decisions, viva, two guides
```

**Reading order for you:** `README.md` → `src/common.h` → `src/stats.h` →
`src/sequential.c` → `src/output.c` → `src/openmp.c` → `scripts/check_correctness.sh`
→ `scripts/run_benchmarks.sh` → `src/mpi.c` (high level) → `src/hybrid.c` (high
level).

---

## 5. Build and run - exact commands

### 5.1 Linux lab machine or Google Colab

```bash
# Once per machine
sudo apt-get update -qq
sudo apt-get install -y build-essential openmpi-bin libopenmpi-dev python3-matplotlib

# From the project root
make all                       # builds bin/seq, bin/omp, bin/mpi, bin/hybrid
make gen                       # builds bin/gen_students
make datasets-small            # 100,000 students -> data/small.csv
make datasets-medium           # 1,000,000 students -> data/medium.csv
make datasets-large            # 10,000,000 students -> data/large.csv
```

Run one version at a time:

```bash
./bin/seq     data/small.csv
./bin/omp     data/small.csv
./bin/mpi     data/small.csv
./bin/hybrid  data/small.csv
```

Control the worker counts:

```bash
OMP_NUM_THREADS=4 ./bin/omp data/small.csv
mpirun --oversubscribe -np 4 ./bin/mpi data/small.csv
OMP_NUM_THREADS=2 mpirun --oversubscribe -np 4 ./bin/hybrid data/small.csv
```

On Colab you are root, so also pass `--allow-run-as-root`. The helper scripts
detect root and add both flags automatically, which is why the recommended
commands are the `make` targets and the scripts, not raw `mpirun`.

### 5.2 Windows (this repository was developed on Windows)

Open **MSYS2 UCRT64** (not cmd.exe, not PowerShell), then:

```bash
export PATH=/ucrt64/bin:$PATH
cd "/d/BS Computer Science/Semester 7 Fall 26/Parallel and Distributed Computing/Semester Project/Group-01_ResultAnalysis"

make all
make datasets-small
./bin/seq.exe data/small.csv
OMP_NUM_THREADS=4 ./bin/omp.exe data/small.csv
./tools/mpirun -np 4 ./bin/mpi.exe data/small.csv
OMP_NUM_THREADS=2 ./tools/mpirun -np 4 ./bin/hybrid.exe data/small.csv
```

Why MSYS2 UCRT64? GCC from MinGW.org 6.3 cannot find `libpthread` when
`-fopenmp` is used. The UCRT64 toolchain (GCC 16.2) provides a working
`libgomp`. Microsoft MPI provides the runtime and `mpiexec`; it has no `mpicc`,
so `tools/mpicc` forwards to GCC and links `-lmsmpi`, and `tools/mpirun` forwards
to `mpiexec` and drops Open MPI-only flags.

If a C executable prints nothing when launched from Git Bash, the UCRT64 DLLs
are not on the path. Run it from the MSYS2 shell after
`export PATH=/ucrt64/bin:$PATH`.

### 5.3 Generate datasets the right way

The generator is supplied by the instructor and **must not be modified**. Its
seed is fixed at 2026, and the random function is xorshift64. Do not "improve"
it, do not change the seed, do not change the output format.

```bash
make gen
./bin/gen_students 100000    data/small.csv
./bin/gen_students 1000000   data/medium.csv
./bin/gen_students 10000000  data/large.csv
```

or simply:

```bash
make datasets
```

Verify the row count without opening the whole file in an editor:

```bash
wc -l data/small.csv        # 100001 lines = 1 header + 100000 students
head -3 data/small.csv
```

Expected:

```text
roll_no,S1,S2,S3,S4,S5
1,...
2,...
```

Each dataset is deterministic: regenerating `small.csv` produces the same bytes,
so the correctness logs and the report numbers stay reproducible.

### 5.4 Expected output

`./bin/seq.exe data/small.csv` prints nine lines to stdout and one line to
stderr. Stdout on the submitted dataset is:

```text
Students: 100000
Overall average: 59.4089
Highest mark: 100(roll 39011, S1)
Lowest mark: 0(roll 24, S2)
Passed/ Failed: 31145/ 68855
Subject averages: S1 59.3610 S2 59.4809 S3 59.4560 S4 59.3863 S5 59.3601
Subject pass rate: S1 79.14% S2 79.28% S3 79.33% S4 79.16% S5 79.11%
Top 10: roll 13611(81.40), roll 88270(81.00), roll 89149(80.80), ...
Time(analysis): 0.0040 s
```

The stderr line looks like:

```text
TIMING read=0.009000 analysis=0.004000 total=0.013000
```

The benchmark scripts read that line. The nine stdout lines are compared
byte-for-byte across versions; the `Time(analysis)` line and the `TIMING` line
are the only things allowed to differ.

---

## 6. Your tasks, step by step

Do these in order. Each task ends with something you can show or say.

### Task 1 - Build from a clean shell

```bash
make clean
make all
ls bin
```

Expected: `seq`, `omp`, `mpi`, `hybrid` (with `.exe` on Windows). If a build
fails, read the first error, not the last. Check that `gcc --version` and
`mpicc --version` work before blaming the source.

**You can now say:** "The Makefile compiles all four versions from the shared
core files with `-O2 -std=c11 -Wall -Wextra -Wpedantic`."

### Task 2 - Generate the small dataset and inspect it

```bash
make datasets-small
wc -l data/small.csv
head -5 data/small.csv
```

**You can now say:** "The generator uses a fixed xorshift64 seed 2026, writes
one header line and one line per student, and marks about 1% of students absent
with mark 0."

### Task 3 - Run the sequential version

```bash
./bin/seq data/small.csv
./bin/seq data/small.csv 2>timing.txt
cat timing.txt
```

Notice that the nine statistics go to stdout and the `TIMING` line goes to
stderr. This separation is deliberate: correctness compares stdout only.

**You can now say:** "The reader is timed separately from the analysis, and the
analysis time is the value used for all speedups."

### Task 4 - Trace one CSV row on paper

Open `src/common.c` and follow a row such as `1,67,45,89,72,55`:

1. `fread` has already put the whole file in `buf`.
2. The header check sees `roll_no` and skips to the first `\n`.
3. `memchr` finds the end of the row.
4. `scan_uint` reads `1` into `roll`.
5. The loop sees `,`, then `scan_uint` reads 67, 45, 89, 72, 55 into `m[0..4]`.
6. Validation checks `roll > 0` and each mark `<= 100`.
7. `rolls[0] = 1`, `marks[0..4] = 67,45,89,72,55`, `count = 1`.
8. The next row begins after the `\n`.

Write this sequence in your notes in your own words. This is a classic viva
question ("show me how one line becomes memory").

### Task 5 - Compute two students by hand through `stats_add_row`

Open `src/stats.c`. For student 1 with marks `67,45,89,72,55`:

1. `total = 67+45+89+72+55 = 328`.
2. Each `subject_sum[s] += mark`.
3. `subject_pass[s]++` for marks ≥ 50; S2 (45) does not pass, so `all_pass = 0`.
4. `students++`, `total_sum += 328`, `failed++`.
5. `stats_add_aggregates` updates high/low for each of the five `(mark, loc)`
   pairs and offers `(roll=1, total=328)` to the Top 10.

Then do student 2 with `38,71,64,50,49`. You should get another failed student,
because S1 = 38 and S5 = 49 are below 50. This exercise makes the code obvious.

**You can now say:** "A student passes overall only if all five subject marks are
at least 50. Subject pass counts are independent of the overall pass count."

### Task 6 - Reproduce the output format

Open `src/output.c` and copy the nine `printf` calls into your notes by hand.
Pay attention to:

- `Passed/ Failed: %lld/ %lld` - space after the slash;
- `Subject averages:` - one space before each `S%d`;
- `Top 10:` - entries separated by comma **and** space;
- `%.4f` for averages, `%.2f` for subject pass rates and top averages;
- `Time(analysis): %.4f s`.

**You can now say:** "The output is a contract. One extra space fails the diff."

### Task 7 - Run OpenMP with different thread counts

```bash
for t in 1 2 4 8; do
  echo "threads=$t"
  OMP_NUM_THREADS=$t ./bin/omp data/medium.csv | tail -1
done
```

On the large dataset the analysis times are approximately:

```text
threads=1  0.301 s
threads=2  0.175 s
threads=4  0.104 s
threads=8  0.080 s
```

Four threads give 3.51× speedup; eight give 4.56×. The machine has four physical
cores and eight logical processors, so the last four workers add less.

**You can now say:** "Scaling stops at the physical core count because
Hyper-Threading siblings share execution units and caches."

### Task 8 - Explain the reduction list

In `src/openmp.c`, find the `reduction(+ : ...)` clause. Count the variables:
students, total, five subject sums, five subject pass counts, passed, failed =
14. Each thread gets a private copy of all 14. At the end, OpenMP adds the
private copies into the shared variables.

**You can now say:** "We use reductions instead of `critical` or `atomic`
because a lock around every row would serialise the loop. A reduction is one
combine per thread at the end, which is O(threads), not O(rows)."

### Task 9 - Explain the per-thread Top 10 and merge

Each thread has a private `stats_t` in a padded block. It updates its own high,
low and Top 10 while walking its slice. After the parallel region, the master
loops over the thread blocks and calls `stats_merge_aggregates()`, which inserts
every local top-ten candidate into the final Top 10.

Why is this correct? Every global Top-10 student is in the top ten of the slice
that owns them. A student cannot be globally top ten and rank eleventh in their
own slice, because there are at most ten students in that slice ahead of them
and those ten are also ahead globally. Therefore merging local lists loses
nobody.

**You can now say:** "The merge is correct by a partition argument, and it is
deterministic because we compare integer totals and break ties by roll number."

### Task 10 - Run the correctness check

```bash
make all
DATASETS="small medium" bash scripts/check_correctness.sh
```

Expected tail:

```text
 RESULT: 24 passed, 0 failed
 All configurations match the sequential baseline exactly.
```

For all three datasets:

```bash
DATASETS="small medium large" bash scripts/check_correctness.sh
# RESULT: 36 passed, 0 failed
```

Open one log, e.g. `results/correctness/small_omp_t4.out`, and compare it with
`results/correctness/small_seq.out`. They are identical except that the time
line was removed by `strip_time`.

**You can now say:** "We compare exact bytes, not floating-point tolerances,
because the specification requires identical statistics for every worker count."

### Task 11 - Run a benchmark and summarize

```bash
# Quick run for practice: 2 runs, medium only
DATASETS="medium" RUNS=2 bash scripts/run_benchmarks.sh

python scripts/summarize_results.py
python scripts/make_plots.py
```

Open `results/raw_timings.csv`: one row per run, not per configuration. Open
`results/summary.csv`: one row per configuration with the **median** of the
runs. Open `results/graphs/`: four PNG files.

**You can now say:** "We keep every raw run so the median can be audited, and
the report uses medians to reduce the effect of one slow run."

### Task 12 - Collect machine info and draft the report sections

```bash
make machine-info
cat results/machine_info.txt
```

Then open `report/report.md` and check that the machine table matches the file
and that the results tables match `results/tables/*.md`. You drafted the
Introduction, the machine table, the results tables and the first version of the
discussion; Sajidullah reviewed the MPI/hybrid paragraphs.

**You can now say:** "The report quotes measured values from the CSV, not
remembered values."

---

## 7. Exact files you should edit

| File | Safe edits for you | Never do this |
|---|---|---|
| `src/common.c` | comments, clearer error messages, additional validation warnings | change the CSV grammar, change `marks` to `int`, skip validation |
| `src/stats.c` | comments, add a test case in a separate file | change the location code, compare averages instead of totals, divide before the end |
| `src/output.c` | comments only | change a label, a space, a precision or the order of lines |
| `src/sequential.c` | comments, timing placement only if you understand it | add OpenMP pragmas; the baseline must stay sequential |
| `src/openmp.c` | `MAX_THREADS`, padding size, comments | remove the reduction, use `critical` in the loop, store per-thread counters adjacently |
| `scripts/check_correctness.sh` | add a configuration to the lists | change the baseline or strip more than the time line |
| `scripts/run_benchmarks.sh` | add a dataset or configuration | change the CSV header or drop raw runs |
| `README.md` | commands, troubleshooting, measured summary | claim results you did not measure |
| `report/report.md` | Introduction, machine, tables, your discussion paragraphs | invent numbers, hide a bad result |

The golden rule: if you edit a shared file, rebuild all four versions and rerun
correctness. "It worked for seq" is not enough.

---

## 8. Code walkthrough of your parts

### 8.1 `src/common.h` and `src/common.c` - the reader

`common.h` declares:

```c
typedef struct {
    long long     count;
    int          *rolls;
    unsigned char *marks;
} dataset_t;

int dataset_load(const char *path, dataset_t *ds, char *errbuf, size_t errlen);
void dataset_free(dataset_t *ds);
```

Why two arrays? Because they are compact and cache-friendly. `rolls[i]` is 4
bytes; `marks[i*5 + s]` is 1 byte per subject. A struct with five `int` marks
would use 24 bytes per student instead of 9.

`dataset_load` in ten steps:

1. `fopen(path, "rb")` - binary mode so Windows does not translate CRLF.
2. `fseek` to the end and `ftell` to get the file size.
3. `malloc(file_size + 1)` and one `fread` of the whole file.
4. NUL-terminate the buffer.
5. Reserve capacity from the file size (`size/16 + 1024`), growing geometrically
   if needed.
6. If the buffer starts with `roll_no`, skip to the first newline (header).
7. For each line, find `\n` with `memchr`, trim trailing `\r`, spaces and tabs.
8. Parse roll with `scan_uint`, then expect five `,` + integer groups.
9. Validate `roll > 0` and `0 ≤ mark ≤ 100`; otherwise increment `bad_lines`
   and skip, printing at most ten warnings.
10. Store into `rolls[count]` and `marks[count*5 + s]`, increment `count`.

Error handling is explicit: every failure writes a message into `errbuf` and
returns −1, and `dataset_free` releases both arrays. There is no global state,
so all four versions use the reader identically.

A beginner question you will hear: "Why not `fscanf`?" Answer: `fscanf` parses
one item at a time through a locked `FILE*`, which is much slower and harder to
validate; one `fread` plus a hand-written scanner keeps the read phase fast and
makes the parser tolerant of CRLF.

### 8.2 `src/stats.h` and `src/stats.c` - the statistics engine

The accumulator:

```c
typedef struct {
    long long students;
    long long total_sum;
    long long subject_sum[NUM_SUBJECTS];
    long long subject_pass[NUM_SUBJECTS];
    long long passed;
    long long failed;
    extreme_t high;       /* { mark, loc } */
    extreme_t low;        /* { mark, loc } */
    top_entry_t top[TOP_N]; /* { roll, total } */
} stats_t;
```

Every sum is `long long` because 10,000,000 × 5 × 100 = 5 × 10⁹ exceeds a
32-bit signed integer (maximum 2,147,483,647). All arithmetic is integer;
`stats_finalize` divides once at the end:

```c
r->overall_average = (double)s->total_sum / ((double)s->students * 5);
r->subject_average[sub] = (double)s->subject_sum[sub] / s->students;
r->subject_pass_rate[sub] = 100.0 * s->subject_pass[sub] / s->students;
```

The location code:

```text
loc = roll_no * 10 + subject_number
```

For roll 39011, S1, loc = 390111; `loc / 10 = 39011`, `loc % 10 = 1`. This gives
a single integer that orders by roll first and by subject second, exactly the
tie rule for highest and lowest.

`stats_add_row` does six things: sum the five marks, add to each subject sum,
count subject passes, decide `all_pass`, update totals and pass/fail, then call
`stats_add_aggregates` for high/low/Top 10. `stats_offer_top` finds the first
slot the candidate beats and shifts the rest down; invalid slots have
`roll = -1` and are treated as worst.

`stats_finalize` also decodes the extreme locations and fills the Top-10 arrays
only up to `top_count`, so fewer than ten students is handled automatically.

### 8.3 `src/sequential.c` - the baseline

The structure is deliberately boring:

```c
double t_start = omp_get_wtime();
dataset_load(...);
double t_read = omp_get_wtime();

stats_t st;
stats_init(&st);
for (long long i = 0; i < ds.count; i++)
    stats_add_row(&st, ds.rolls[i], ds.marks + i * 5);

double t_done = omp_get_wtime();
stats_finalize(&st, &res);
output_print(&res, t_done - t_read);
output_print_timing(t_read - t_start, t_done - t_read, t_done - t_start);
```

One pass, no copies, one call per student. It uses `omp_get_wtime()` even though
there is no OpenMP pragma, because linking with `-fopenmp` gives a portable
high-resolution clock and keeps the timing method identical to the OpenMP
version.

The baseline is the reference for correctness. If you optimise it later (for
example, inline the function), you must rerun all 36 comparisons.

### 8.4 `src/openmp.c` - your parallel version

The core:

```c
#pragma omp parallel num_threads(nthreads) reduction(+: g_students, g_total,
        g_s1, g_s2, g_s3, g_s4, g_s5,
        g_p1, g_p2, g_p3, g_p4, g_p5, g_passed, g_failed)
{
    stats_t *local = &g_locals[omp_get_thread_num()].agg;
    stats_init(local);

#pragma omp for schedule(static)
    for (long long i = 0; i < ds.count; i++) {
        const unsigned char *m = ds.marks + i * 5;
        int v1 = m[0], v2 = m[1], v3 = m[2], v4 = m[3], v5 = m[4];
        int total = v1 + v2 + v3 + v4 + v5;
        /* 14 reduction updates, 5 pass checks, all/passed decision */
        stats_add_aggregates(local, ds.rolls[i], m);
    }
}
```

Key decisions:

- **One parallel region**, not one region per statistic. Fork-join cost is paid
  once.
- **`schedule(static)`** gives each thread one contiguous range, which is good
  for the prefetcher and for cache locality.
- **14 reduction variables** for sums and counts. No `critical`, no `atomic`.
- **Per-thread `stats_t`** for high, low and Top 10. Merged after the region.
- **Padding**: `sizeof(stats_t)` is 208 bytes; the pad brings it to 256 bytes,
  a multiple of 64. The static array is 64-byte aligned. Two threads never write
  the same line.

The merge:

```c
stats_t st;
stats_init(&st);
for (int t = 0; t < nthreads; t++)
    stats_merge_aggregates(&st, &g_locals[t].agg);
/* then copy the 14 reduction results into st */
stats_finalize(&st, &res);
```

If you are asked "why not use a critical section?", answer: a critical section
inside the loop would allow only one thread at a time to update the statistics,
turning the parallel loop into a serial loop plus overhead. A reduction does one
combine per thread after the loop, so the hot loop stays lock-free.

If you are asked "why not one global Top 10 protected by a lock?", the same
answer: ten insertions per row under a lock would serialise. Local lists plus a
merge are both faster and deterministic.

### 8.5 `src/output.c` - the contract

Nine `printf` lines, exact labels, exact spacing, `%.4f` for averages, `%.2f`
for percentages and top averages, and one `fprintf(stderr, ...)` for `TIMING`.
The `Top 10` loop prints `""` before the first entry and `","` before the rest,
while the format string starts with a space, producing `, roll ...` - comma and
space, as required.

If you ever print debug information, send it to stderr, never stdout. One
extra stdout line breaks the diff.

### 8.6 The scripts you own

**`check_correctness.sh`** creates a baseline `.out` per dataset with the time
line stripped, runs each configuration into its own `.out`, compares with
`diff -q`, and on failure writes a unified diff. It exits non-zero if anything
fails, which is what makes it usable in automation.

**`run_benchmarks.sh`** runs each configuration `RUNS` times (default 5), reads
the `TIMING` line from stderr with `timing_field`, and appends one row per run
to `raw_timings.csv`. The header is fixed. It never overwrites previous data,
so delete the CSV if you want a fresh benchmark.

**`summarize_results.py`** groups raw rows by configuration, takes the median of
read/analysis/total, and computes speedup and efficiency against the sequential
median for the same dataset. It writes `summary.csv` and one Markdown table per
dataset.

**`make_plots.py`** reads `summary.csv` and draws four graphs: speedup vs
workers, efficiency vs workers, analysis time vs dataset size on log-log axes,
and a stacked read-vs-analysis bar chart.

**`machine_info.sh`** collects OS, CPU, cores, RAM, GCC, MPI and Python
versions. On Windows it uses PowerShell for hardware information; on Linux it
uses `lscpu` and `free`.

---

## 9. Sajidullah's parts - enough to explain the whole system

You do not need to write the MPI code from memory, but you must be able to draw
the picture and answer the obvious questions. This section is your safety net.

### 9.1 MPI in one page

Rank 0 reads the file. Every rank learns `n`. The rows are divided with:

```text
base = n / P
rem  = n % P
rows(r)  = base + (r < rem ? 1 : 0)
displ(r) = r * base + min(r, rem)
```

Then:

- `MPI_Scatterv` sends `rolls` (count `rows(r)`, `MPI_INT`) and `marks` (count
  `rows(r) * 5`, `MPI_UNSIGNED_CHAR`, displacement `displ(r) * 5`).
- Each rank runs the same per-row statistics on its own slice.
- `MPI_Reduce(MPI_SUM)` combines 14 `long long` values.
- `MPI_MAXLOC` and `MPI_MINLOC` on `MPI_2INT` pairs `(mark, location)` combine
  the extremes, with the smaller location winning ties.
- `MPI_Gather` collects 20 integers per rank (10 pairs of roll and total); rank 0
  merges them.
- Rank 0 prints; all other ranks print nothing.
- `MPI_Barrier` precedes the analysis timer; `MPI_Reduce(MPI_MAX)` reports the
  slowest rank's time.

Why rank 0 reads and scatters? Because it makes the distributed-memory boundary
visible: only one process sees the whole file, and every other process receives
a private copy of its slice. It is more instructive than every rank opening the
same file.

Why `MPI_2INT` and not two separate reductions? Because the mark and the
location must stay paired. If you reduce the mark and the location separately,
you can pair the maximum mark with the location of a different mark. `MAXLOC`
reduces the pair and returns the location of the winning mark.

Why sentinels? A rank with zero rows must not contribute a fake extreme.
`(-1, INT_MAX)` for max and `(101, INT_MAX)` for min lose to any real mark.

### 9.2 Hybrid in one page

The hybrid version is the MPI version plus an OpenMP region inside each rank.
It calls:

```c
MPI_Init_thread(&argc, &argv, MPI_THREAD_FUNNELED, &provided);
```

`MPI_THREAD_FUNNELED` means: the process may be multi-threaded, but only the
thread that called `MPI_Init_thread` (the master) may make MPI calls. That is
exactly how the code is written: the OpenMP workers only touch local arrays;
the master performs the reductions and gather after the parallel region.

The tested combinations are 1×8, 2×4, 4×2 and 8×1 (processes × threads). On the
large dataset the medians are 0.0653, 0.0672, 0.0659 and 0.0627 s. The 8×1 case
is nominally fastest, but with one thread per rank it is effectively MPI, and its
advantage comes partly from a faster inline loop, so do not claim that "hybrid
is 20% faster than MPI" without the caveat.

### 9.3 How to explain your partner's part

Use this three-minute script. It is honest, accurate, and hands the deep details
to Sajidullah without looking unprepared.

> "Rank 0 reads the CSV and parses it into two compact arrays. We compute how
> many rows each rank gets with `base = n/P` and `rem = n%P`; ranks below `rem`
> get one extra row. `MPI_Scatterv` sends each rank its own rolls and marks. Each
> rank analyses only its slice - sums, subject pass counts, overall pass/fail,
> highest and lowest with a location code, and a local Top 10. The sums are
> combined with `MPI_Reduce` and `MPI_SUM`. The highest and lowest use
> `MPI_MAXLOC` and `MPI_MINLOC` on `(mark, location)` pairs, which keeps the mark
> and the tie-breaking location together. The local Top 10 lists are gathered to
> rank 0 and merged with integer totals and roll-number ties. Only rank 0 prints.
> Timing starts after a barrier and the slowest rank's analysis time is reported
> with `MPI_Reduce(MPI_MAX)`.
>
> The hybrid version does the same distribution, but each rank uses OpenMP
> threads on its slice. It initialises with `MPI_THREAD_FUNNELED`, and only the
> master thread makes MPI calls; the workers only compute local statistics.
> Sajidullah can go deeper into the scatter counts and the hybrid thread-level
> details if you want."

If the instructor asks a deep question, say: "Sajidullah implemented that part;
my understanding is ... [give the one-page explanation], and he can confirm the
exact buffer counts." Do not invent numbers.

### 9.4 The one number to remember

On the large dataset, the analysis phase goes from 0.365 s sequentially to
0.080 s with 8 OpenMP threads, 0.079 s with 8 MPI processes, and 0.063 s with
hybrid 8×1. The end-to-end time goes from 1.231 s to about 0.957 s, only 1.29×,
because reading takes 0.87-0.92 s. If you remember one sentence, remember that
one.

---

## 10. How correctness is verified

### 10.1 The method

1. Run `bin/seq` on a dataset and save stdout as the baseline.
2. Run the parallel version with a given worker count.
3. Remove the line that starts with `Time(analysis):` from both files.
4. Compare the remaining text with `diff`.
5. If anything differs, save a unified diff and fail.

Only the time line is removed. The `TIMING` line is on stderr and is never part
of the comparison.

### 10.2 Why exact comparison

Floating-point averages are computed by dividing the same integer sums at the
end, so all versions produce the same bits. There is no reason to allow a
tolerance. A tolerance would hide a real bug such as a missing row or a wrong
tie break.

### 10.3 The matrix

Per dataset:

| Version | Configurations |
|---|---|
| OpenMP | 1, 2, 4, 8 threads |
| MPI | 1, 2, 4, 8 processes |
| Hybrid | 1×8, 2×4, 4×2, 8×1 |

That is 12 per dataset and 36 for three datasets. All 36 passed. The logs are
in `results/correctness/`.

### 10.4 Reading a failure

If you see:

```text
[FAIL] medium MPI 4 process(es)
```

open `results/correctness/medium_mpi_p4.diff`. A typical diff is:

```diff
-Top 10: roll 771682(86.20), roll 5203033(85.60), ...
+Top 10: roll 771682(86.20), roll 5203033(85.60), ...
```

Look for the first differing character. Common causes: a tie broken by the wrong
rule, a rank printing an extra line, or a missing row because a scatter count was
wrong. The diff tells you which statistic; the code tells you why.

### 10.5 Adding a configuration

To test MPI with 5 processes, add `5` to the `for p in 1 2 4 8` list in
`check_correctness.sh` (or run the command manually). Do not remove the required
configurations. Uneven division is already exercised by `n` not divisible by 3,
5 or 7; test those manually at least once.

---

## 11. Timing, speedup, efficiency, Amdahl

### 11.1 What is measured

- **Read time**: `dataset_load`, plus rank-0 parse and scatter in MPI/hybrid.
- **Analysis time**: the per-row statistics plus the merge plus the MPI
  collectives.
- **Total time**: read + analysis.

`TIMING read=... analysis=... total=...` goes to stderr. The stdout time line is
for humans; the stderr line is for scripts.

### 11.2 Why medians

Five runs per configuration. A single run can be disturbed by the operating
system, a background process, or thermal frequency changes. The median is the
middle value, which is less sensitive to one outlier than the mean. The raw CSV
keeps every run so anyone can recompute the median.

### 11.3 The formulas and one worked example

```text
S(p) = T1 / Tp
E(p) = S(p) / p × 100%
```

Large dataset, OpenMP 4 threads:

```text
T1 = 0.365 s
T4 = 0.104 s
S(4) = 0.365 / 0.104 = 3.51
E(4) = 3.51 / 4 × 100% = 87.7%
```

Large dataset, hybrid 8×1:

```text
T1 = 0.365 s
T8 = 0.0627 s
S(8) = 5.82
E(8) = 72.7%
```

Note: `p` for hybrid is processes × threads, not processes alone.

### 11.4 Amdahl example and false-sharing evidence

Amdahl inversion:

```text
f = (1/S − 1/p) / (1 − 1/p)
```

For MPI at p = 8, S = 4.636:

```text
f = (0.2157 − 0.125) / 0.875 = 0.1037 ≈ 10.4%
```

So about 10% of the measured analysis behaves serially. That includes merge and
reduction overheads, synchronisation, and memory stalls, not just literal serial
code.

False-sharing microbenchmark (median of five runs, 100M increments per thread):

| Threads | Packed | Padded | Ratio |
|---:|---:|---:|---:|
| 1 | 0.156 s | 0.160 s | 0.97 |
| 2 | 0.276 s | 0.158 s | 1.75 |
| 4 | 0.402 s | 0.164 s | 2.45 |
| 8 | 0.853 s | 0.189 s | 4.51 |

The lesson: independent counters are not enough; they must also live on
different cache lines. Our `stats_t` blocks are padded to 256 bytes for exactly
this reason.

### 11.5 Why total speedup is small

Reading 238 MB takes about 0.87 s and does not get faster with more workers. The
sequential total is 1.231 s; the best parallel total is about 0.957 s. That is
1.29×, even though the analysis part is 5.82× faster. If you are asked "why is
your speedup so low?", the answer is "because you are looking at total time; the
analysis speedup is 4.5-5.8×, and the read is 71-93% of total time." Show both
numbers.

---

## 12. Common bugs and exact fixes

| Symptom | Likely cause | Fix |
|---|---|---|
| `fatal error: omp.h: No such file` | compiling without `-fopenmp` | use the Makefile target; OpenMP flags are in `OMPFLAGS` |
| `cannot find -lpthread` on Windows | old MinGW.org GCC | use MSYS2 UCRT64 GCC, not MinGW.org |
| Program prints nothing in Git Bash | UCRT64 DLLs not on `PATH` | run in MSYS2 with `export PATH=/ucrt64/bin:$PATH` |
| `mpicc: command not found` | MS-MPI has no compiler driver / Open MPI not installed | use `tools/mpicc` or install `openmpi-bin libopenmpi-dev` |
| `not enough slots available` | more processes than slots | add `--oversubscribe`; scripts do it automatically |
| `mpirun` refuses to run as root | Colab/root environment | add `--allow-run-as-root`; scripts do it automatically |
| Wrong average, e.g. 12.34 instead of 59.40 | integer division or 32-bit overflow | use `long long` and divide once in double |
| Passed + failed ≠ students | counted one of them twice or skipped a row | check the `if/else`; rerun correctness |
| Highest mark wrong on ties | compared marks but not locations | use location = roll×10+subject and the smaller location |
| Top 10 order wrong on ties | compared floating averages | compare integer totals, tie-break smaller roll |
| Output differs by one space | edited a label or separator | restore `output.c` exactly |
| Diff fails only on the time line | forgot to strip it | `strip_time` or `sed '/^Time(analysis):/d'` |
| `diff: command not found` (MSYS2) | diffutils not installed | `pacman -S diffutils` |
| OpenMP ignores `OMP_NUM_THREADS` | variable not exported or set in the wrong shell | `export OMP_NUM_THREADS=4` before the command |
| Speedup > p at p=1 | different inner loop between seq and omp | explain the code-path difference; it is not parallelism |
| Small dataset timings jump by 1 ms | Windows clock resolution | use medium/large for scaling claims |
| `data/small.csv` missing | datasets not generated | `make datasets-small` |
| CSV changed by hand | editing generated data | regenerate with the supplied generator; never edit CSVs |

---

## 13. Viva questions for your parts

The answers are short on purpose. Say the short answer, then add one sentence of
evidence.

**Q1. What does `dataset_load` do?**
It reads the whole CSV in one `fread`, skips the header, parses each line into a
roll and five marks, validates them, and stores them in two compact arrays.

**Q2. Why two arrays instead of an array of structs?**
Nine bytes per student instead of 24, so 90 MB instead of 240 MB for 10M
students, and about seven students per cache line. Better capacity and better
cache behaviour.

**Q3. Why `long long`?**
Ten million students times five subjects times 100 marks is 5 × 10⁹, which
overflows a 32-bit signed int. Every sum and count that can grow beyond 2.1 × 10⁹
is 64-bit.

**Q4. Why divide only at the end?**
Integer sums are exact and identical across versions. Dividing once avoids
accumulated floating-point error and makes the outputs byte-identical.

**Q5. How is a student's overall pass decided?**
All five subject marks must be at least 50. A mark of 50 passes; 49 fails.

**Q6. What is the location code and why?**
`roll_no × 10 + subject_number`. It orders by roll first and subject second,
which implements "first occurrence" and "lower subject number" with one integer.

**Q7. How does the sequential version work?**
One pass over the arrays, calling `stats_add_row` per student, then finalize and
print. Read and analysis are timed separately with `omp_get_wtime()`.

**Q8. What is OpenMP's fork-join model?**
The master thread forks a team at the parallel region and joins at the end.
Code outside the region is serial.

**Q9. What is a reduction?**
Each thread accumulates a private partial value; the runtime combines the
partials with an operator at the end. No lock in the loop.

**Q10. Why not use `critical` or `atomic` in the loop?**
They allow one thread at a time, serialising the hot loop. Reductions combine
once per thread, so the loop stays parallel.

**Q11. How is the highest mark found in OpenMP?**
Each thread keeps a local `(mark, location)` candidate; after the region the
master merges the candidates with the same tie rule.

**Q12. How is the Top 10 merged?**
Each thread keeps a local top ten. The master inserts all local candidates into
one list using integer total, then smaller roll. Correct because a global top-ten
student is in the top ten of the slice that owns them.

**Q13. Why compare totals, not averages?**
Averages are totals divided by 5, so the order is the same, but floating-point
comparison can tie differently. Integer totals are exact and deterministic.

**Q14. What is false sharing?**
Two threads write different variables on the same cache line; the line bounces
between caches and performance drops. We pad each thread's block to 256 bytes.

**Q15. Why is `stats_t` 256 bytes?**
208 bytes of fields plus 48 bytes of padding, a multiple of 64, so each thread's
block starts on a new cache line and does not share with a neighbour.

**Q16. What does `schedule(static)` do?**
It gives each thread one contiguous chunk of the iteration space, decided before
the loop. Good locality, low scheduling overhead, and deterministic assignment.

**Q17. What is the difference between read time and analysis time?**
Read time is loading and parsing (and distribution in MPI). Analysis time is
computing statistics and merging. Speedup uses analysis time.

**Q18. Why run five times and take the median?**
To reduce the effect of a single disturbed run. The raw CSV keeps every run so
the median is auditable.

**Q19. What is speedup and efficiency?**
`S = T1/Tp`, `E = S/p × 100%`. Perfect is S = p and E = 100%.

**Q20. What is Amdahl's law?**
`S(p) = 1/(f + (1−f)/p)`; a serial fraction f caps speedup at 1/f. Our analysis
fraction is about 5-11%; the read makes the total-time ceiling about 1.34×.

**Q21. Why is the OpenMP p=1 time faster than sequential?**
The OpenMP loop uses scalar accumulators feeding reductions, while the
sequential baseline calls the `stats_add_row` helper. It is a code-path effect,
not parallelism. We report it honestly and keep the sequential baseline as T1.

**Q22. Why does scaling flatten after four threads?**
The CPU has four physical cores and eight logical processors. Hyper-Threading
siblings share execution units, so the extra four workers add less than a
factor of two.

**Q23. How do you know the parallel answers are correct?**
We compare exact stdout bytes against the sequential baseline for 12
configurations per dataset, 36 total, and an independent NumPy implementation
matched on medium and large.

**Q24. What if a CSV row is malformed?**
The parser skips it, prints at most ten warnings, and continues. A file with no
valid rows is an error.

**Q25. Can you change the generator?**
No. It is supplied, the seed is fixed at 2026, and the output format is part of
the specification.

---

## 14. Viva questions for the whole project

**Q1. Why four versions?**
To compare shared memory, distributed memory and hybrid models on the same
problem and show the trade-offs.

**Q2. What is the difference between OpenMP and MPI in one sentence?**
OpenMP uses threads sharing one address space; MPI uses processes with private
memory that exchange messages.

**Q3. Which version is fastest on the large dataset?**
Hybrid 8×1 in analysis (0.0627 s), but it is effectively MPI; among real hybrid
configurations the four are within noise. OpenMP is simplest and best overall on
one node.

**Q4. Why is MPI slower than OpenMP on one machine at small sizes?**
Process startup, scattering and collectives cost more than the tiny analysis,
so the overhead dominates.

**Q5. What is `MPI_Scatterv`?**
A collective that sends a different slice of an array from one root to each
process, using per-process counts and displacements.

**Q6. Why `MPI_MAXLOC`?**
It reduces `(value, location)` pairs and returns the location belonging to the
winning value; on ties it returns the smaller location, matching our rule.

**Q7. Why `MPI_Gather` for Top 10?**
Each rank has a local top ten; gathering 20 integers per rank lets rank 0 merge
them deterministically.

**Q8. Why does only rank 0 print?**
Otherwise the same nine lines would appear P times, corrupting the output
comparison. The specification requires one canonical output.

**Q9. What is `MPI_THREAD_FUNNELED`?**
The process may have multiple threads, but only the master thread may call MPI.

**Q10. Where is the barrier and why?**
Before the analysis timer, so all ranks start measuring at the same point and
distribution is not hidden inside the analysis time.

**Q11. How is the MPI analysis time reported?**
The maximum over ranks, using `MPI_Reduce(MPI_MAX)`, because the slowest rank
determines when the work is done.

**Q12. What limits end-to-end speedup?**
The serial read: 238 MB in about 0.87 s, 71-93% of total time. Amdahl's law caps
the total speedup at about 1.34×.

**Q13. What is the hybrid advantage?**
On a cluster it reduces the number of ranks and messages while using all cores
inside a node. On one node it adds little over OpenMP.

**Q14. How do you handle uneven division?**
`base = n/P`, `rem = n%P`; the first `rem` ranks get one extra row, and
displacements account for the extras.

**Q15. What happens if a rank gets zero rows?**
It keeps sentinel extremes and an empty Top 10, contributes zero to the sums,
and cannot change the global result.

---

## 15. Model long answers (practice out loud)

### 15.1 "Walk me through one run of your OpenMP program."

"The program asks `omp_get_max_threads()` or reads `OMP_NUM_THREADS`. It loads
the CSV with the shared reader into two compact arrays and records the read
time. Then it opens one parallel region with fourteen reduction variables and a
static `omp for`. Each thread initialises a private padded `stats_t` and walks
one contiguous slice. For each student it updates the reductions for sums and
pass counts, and updates its private high, low and Top 10. At the end of the
region the threads join. The master merges the ten per-thread blocks into one
`stats_t`, copies the fourteen reduction results, calls `stats_finalize` to
divide once, and prints the nine lines. The `TIMING` line on stderr reports read,
analysis and total."

### 15.2 "Why is the answer identical for every thread count?"

"Because the arithmetic is integer and the merges are deterministic. Every row
is counted exactly once. The sums are associative and exact in 64-bit integers.
The highest and lowest use a total order on `(mark, location)`, and the Top 10
uses a total order on `(total, roll)`. Merging partial results preserves the
order, so the final answer does not depend on how rows were split. The only
thing that changes is time."

### 15.3 "Why is your speedup not 8× on 8 threads?"

"Three reasons. First, the machine has four physical cores and eight logical
processors, so four workers already use all physical cores; the last four share
execution units. Second, part of the measured analysis is not parallel: the
merge, reduction finalisation, thread startup and memory stalls, which Amdahl's
law estimates at about 5-11%. Third, the end-to-end time includes a serial read
of 238 MB, so total speedup is only about 1.3× even though the analysis is
4.5-5.8× faster."

### 15.4 "Explain the Top 10 correctness in parallel."

"Partition the students among threads or ranks. Any student in the global top
ten must be in the top ten of their own partition. If they were eleventh in
their partition, ten students there would have higher totals (or equal totals
with smaller rolls), so they could not be global top ten. Therefore keeping ten
candidates per partition and merging them is sufficient. We use integer totals
and tie-break by smaller roll, so the merge is deterministic."

### 15.5 "What would you do differently with more time?"

"Parallelise the read with memory mapping or multiple parsing threads, because
the read is now the bottleneck; add an oversubscribed run on a smaller machine to
show contention; and repeat the false-sharing and cache experiments with `perf`
on Linux to count cache misses directly. We would not change the output format or
the generator, because the specification fixes them."

---

## 16. Final checklist before submission

- [ ] `make all` succeeds from a clean shell.
- [ ] `make datasets` regenerates the three CSVs and `wc -l` matches 100001,
      1000001, 10000001.
- [ ] `DATASETS="small medium large" bash scripts/check_correctness.sh` reports
      36 passed, 0 failed.
- [ ] `make bench` has been run with 5 runs per configuration; `raw_timings.csv`
      has one row per run.
- [ ] `make summarize` produced `summary.csv` and three table files.
- [ ] `make plots` produced four PNGs in `results/graphs/`.
- [ ] `make machine-info` produced `results/machine_info.txt`.
- [ ] `report/report.pdf` exists and is 8-12 pages.
- [ ] The report's machine table and result tables match the CSV files.
- [ ] `README.md` build and run commands work on a fresh machine.
- [ ] `docs/GUIDE_Hamza_4962.md` and `docs/GUIDE_Sajidullah_4995.md` are present.
- [ ] `CONTRIBUTION_STATEMENT.md` has one paragraph for each member.
- [ ] `data/*.csv` are **not** in the ZIP.
- [ ] `bin/`, object files and temporary outputs are **not** in the ZIP.
- [ ] The ZIP is named `Group-01_ResultAnalysis.zip`.
- [ ] Both members can run the demo without notes.
- [ ] Both members can answer the questions in Section 13, 14 and
      `docs/VIVA_PREP.md`.

---

## 17. What to demo live (10 minutes)

### Minute 0-1: show the repository

```bash
ls
ls src scripts results/graphs
```

Say: "Four C11 versions share one reader, one statistics engine and one output
function. Data, binaries and raw timings are separated."

### Minute 1-3: build and run sequential

```bash
make all
./bin/seq data/medium.csv
```

Point at the nine lines and the `TIMING` line.

### Minute 3-5: run OpenMP and MPI on medium

```bash
OMP_NUM_THREADS=4 ./bin/omp data/medium.csv
mpirun --oversubscribe -np 4 ./bin/mpi data/medium.csv
```

If running from the scripts/Windows, use the helper launchers. Say: "Same nine
lines; only the time differs."

### Minute 5-6: prove correctness live

```bash
./bin/seq data/medium.csv | sed '/^Time(analysis):/d' > /tmp/a
OMP_NUM_THREADS=4 ./bin/omp data/medium.csv | sed '/^Time(analysis):/d' > /tmp/b
diff /tmp/a /tmp/b && echo IDENTICAL
```

### Minute 6-8: show the tables and graphs

Open `results/tables/large_table.md`, then `results/graphs/speedup_large.png`
and `read_vs_analysis_stacked.png`. Say: "Analysis scales to about 4.5-5.8× on
eight workers; total time improves only 1.29× because reading dominates."

### Minute 8-10: answer questions

Use Sections 13-15. If asked something deep about MPI, use Section 9.3 and hand
the detail to Sajidullah without guessing.

---

## 18. If the speedup is poor, say this

Do not apologise and do not invent a better number. Say:

> "On this machine the analysis speedup at eight workers is 4.56× for OpenMP,
> 4.64× for MPI and 5.82× for hybrid 8×1. The machine has four physical cores
> and eight logical processors, so scaling flattens after four workers. Amdahl's
> law estimates a 5-11% serial/overhead fraction in the analysis phase. The
> end-to-end speedup is only 1.29× because reading and parsing 238 MB is serial
> and takes 0.87-0.92 s, which is 71-93% of total time. The report states this
> explicitly; we did not try to hide the read cost."

If the instructor says "your MPI is slower than OpenMP", say: "Yes, at small
sizes and equal worker counts, because process startup, scatter and collectives
cost more than the analysis. At eight workers on the large dataset the analysis
times are within 2%, and the remaining difference is the serial scatter."

If the instructor says "your speedup is greater than p at p=1", say: "That is a
code-path effect: the OpenMP loop inlines the counters while the sequential
baseline calls `stats_add_row`. It is not parallelism, and we kept the sequential
baseline as T1 as the specification requires."

---

## 19. How to explain the AI and learning process honestly

The project rules allow AI assistance only according to the course policy in
`docs/INTEGRITY_AND_AI_USE.md`. If asked how you used it, say:

> "We used AI as a tutor and reviewer: to explain OpenMP reductions, to check our
> understanding of MPI collectives, and to review the report for inconsistencies.
> We ran every command ourselves, generated the datasets ourselves, and verified
> all outputs against the sequential baseline. The design decisions and the
> explanations in the report are ours; the measured numbers come from our
> machine."

Then demonstrate: run the build, run the correctness check, explain a function
line by line. Honesty plus a live demonstration is far stronger than claiming you
wrote every character without help.

Do not claim you wrote code you cannot explain. If you do not know a detail, say
"I would check `mpi.c`" and then read it - that is a normal engineering answer.

---

## 20. Mini glossary

| Term | Meaning in this project |
|---|---|
| **Analysis time** | Time to compute statistics, including merges and MPI collectives; the basis of speedup |
| **Amdahl's law** | Speedup limit from a serial fraction: `S(p) = 1/(f + (1−f)/p)` |
| **Barrier** | Collective that waits until every process arrives; used before the analysis timer |
| **Blocking call** | A call that does not return until it is safe to reuse the buffer |
| **Cache line** | The 64-byte unit transferred between memory and cache |
| **Collective** | An MPI operation involving all processes of a communicator |
| **Communicator** | A named group of processes; this project uses `MPI_COMM_WORLD` |
| **Compact layout** | 4-byte roll plus 5 one-byte marks per student (9 bytes) |
| **Efficiency** | `S(p)/p × 100%`; 100% is perfect scaling |
| **False sharing** | Different variables on the same cache line written by different threads |
| **Fork-join** | OpenMP's model: fork a team at a parallel region, join at its end |
| **Gather** | Collective that collects one block from each process into one process |
| **Location code** | `roll × 10 + subject`, used to break extreme-mark ties |
| **`long long`** | 64-bit integer; required because the total sum exceeds 32 bits |
| **Median** | Middle value of five runs; robust to one slow run |
| **MPI** | Message Passing Interface; distributed-memory parallel programming |
| **`MPI_MAXLOC`** | Reduce `(value, location)` pairs, returning the winning location |
| **`MPI_THREAD_FUNNELED`** | Thread level where only the master thread calls MPI |
| **OpenMP** | Shared-memory parallel programming with compiler pragmas |
| **Process** | A running program with its own memory; an MPI rank is a process |
| **Rank** | The unique number of a process in a communicator |
| **Read time** | Time to load and parse the CSV (and scatter in MPI) |
| **Reduction** | Private per-thread accumulation followed by a combine |
| **Race condition** | Unsynchronised concurrent access, at least one write; result depends on timing |
| **Scatter** | Collective that sends a different slice to each process |
| **Sentinel** | A starting extreme value that loses to any real mark |
| **Speedup** | `T1/Tp`; how many times faster than sequential analysis |
| **Static schedule** | Each thread gets one fixed contiguous chunk of the loop |
| **Thread** | An execution stream inside a process, sharing its memory |
| **Top 10** | Ten highest integer totals, ties broken by smaller roll |

---

### One last thing

If you remember only five facts, remember these:

1. Nine bytes per student, `long long` sums, divide once.
2. Read time and analysis time are separate; speedup uses analysis time.
3. OpenMP = reductions + per-thread padded blocks; no locks in the loop.
4. MPI = rank 0 reads and scatters; each rank analyses its slice; collectives
   combine; only rank 0 prints.
5. The read is 71-93% of total time, so total speedup is about 1.3× even though
   the analysis scales 4.5-5.8×.

You can explain all five. That is enough to pass the viva with confidence.
