# Sajidullah Khan - Study & Implementation Guide

**Roll number:** 4995-FOC/BSCS/F23-B
**Project:** Parallel and Distributed Student Result Analysis System
**Your role:** distributed-memory architect - MPI, hybrid MPI+OpenMP, timing
methodology, and performance analysis.

> Read this guide with the repository open. Every section names the file you
> should look at. If a term is unfamiliar, jump to §20 (glossary) first, then
> come back. Nothing here requires knowledge beyond C, the course slides, and
> the ability to run a terminal command.

---

## 1. Who you are and what you own

You own the **hard parts** of the project:

1. the MPI version architecture (`src/mpi.c`),
2. the uneven division of rows and the `MPI_Scatterv` counts/displacements,
3. the MPI reductions: `MPI_SUM`, `MPI_MAXLOC`, `MPI_MINLOC`,
4. the Top-10 `MPI_Gather` and the deterministic merge at rank 0,
5. the hybrid version (`src/hybrid.c`): `MPI_Init_thread`,
   `MPI_THREAD_FUNNELED`, MPI distribution + OpenMP inside each rank,
6. the timing rules for MPI/hybrid (barrier, slowest rank, what is included),
7. the performance analysis: speedup, efficiency, Amdahl's law, communication
   cost, false sharing and memory-bandwidth discussion,
8. the MPI/hybrid answers in the viva.

You do **not** own the reader, the sequential version, or the OpenMP version -
Hamza owns those. But you must be able to explain them, because the examiner can
ask you anything. §9 is your safety net.

---

## 2. The whole project story in simple language

Imagine 10,000,000 exam sheets arrive. One teacher (the sequential program)
reads every sheet, adds marks, tracks pass/fail, remembers the best and worst
mark, and keeps a list of the ten best students. Correct, but slow.

**Distributed-memory idea (MPI).** Put a coordinator (rank 0) in a room with the
full stack of sheets. Divide the stack into `p` piles, one per helper (rank).
The coordinator drives to each helper and hands over the pile (this is
`MPI_Scatterv`). Each helper works alone in their own room with their own
notes - they cannot see anyone else's pile. Each helper produces a small
summary: total marks, pass counts, their best/worst mark, and their ten best
students. Helpers send only the summaries back (reductions and gather). The
coordinator combines summaries and writes the final report. That is exactly
`src/mpi.c`.

**Shared-memory idea (OpenMP).** The same teacher hires helpers who all stand
around **one big table** with the full stack. They split the rows, everyone
touches the same arrays, and they combine counts with a `reduction`. That is
`src/openmp.c`.

**Hybrid idea.** A school with several rooms. Each room gets a pile by MPI; inside
a room, several helpers share the pile (OpenMP). Results travel between rooms
by MPI, inside a room by shared memory. That is `src/hybrid.c`.

**The punchline.** The answer must be identical in all four stories. A fast but
wrong answer scores zero. That is why the shared `stats.c` exists and why every
output is diffed against `bin/seq`.

---

## 3. Course concepts you must be able to explain

### 3.1 Process vs thread (30-second refresher)

A **process** has its own address space; two processes cannot read each other's
variables. A **thread** lives inside a process and shares its address space.
MPI ranks are processes → no shared variables → messages. OpenMP threads share
the arrays → need reductions and careful writes.

### 3.2 Shared vs distributed memory

* Shared: one array, many readers/writers, synchronization needed.
* Distributed: every rank has a private copy; data movement is explicit.
* In `mpi.c`, after the scatter, `my_marks` is private; `ds.marks` is only used
  by rank 0 to send. A rank must never read another rank's variables - it
  physically cannot.

### 3.3 Rank, size, communicator

* Communicator: a named group of processes plus a context. `MPI_COMM_WORLD`
  contains all processes.
* Rank: 0 … size−1, your index in the group.
* Size: how many processes.
* In code: `MPI_Comm_rank(MPI_COMM_WORLD, &rank);`
  `MPI_Comm_size(MPI_COMM_WORLD, &size);`

### 3.4 Collective communication

A call in which every process in the communicator participates. If one rank
skips it, the program hangs. Ours: `Bcast`, `Scatterv`, `Reduce`, `Gather`,
`Barrier`. All are **blocking**: they return when the local operation is done.

### 3.5 Reduction

Combining one value per rank into one value. `MPI_Reduce` with `MPI_SUM` adds;
`MPI_MAXLOC` picks the largest pair. Think "vertical addition across ranks".

### 3.6 `MPI_MAXLOC` / `MPI_MINLOC`

They reduce **pairs**: `(value, index)`. MAXLOC returns the pair with the
largest value and, for equal values, the **smallest index**. We encode the tie
rule into the index: `location = roll*10 + subject`.

### 3.7 Blocking vs non-blocking

Blocking calls wait; non-blocking calls (`MPI_Isend`) return immediately and
complete later. We use only blocking collectives, which is simpler and correct;
non-blocking overlap is listed as future work.

### 3.8 Amdahl's law

If a fraction `f` is serial, the best speedup with p workers is
`1 / (f + (1−f)/p)`. More workers cannot help the serial part. Our serial parts:
reading/parsing (and scattering), merging, printing. Even perfect parallel
analysis is capped when the serial part is large.

### 3.9 Speedup and efficiency

`S(p) = T1 / Tp` and `E(p) = S(p) / p × 100%`, using **analysis** time. Hybrid
`p = processes × threads`.

### 3.10 False sharing

Two cores writing different variables on the same 64-byte cache line cause
coherence traffic. Fix: pad/align per-thread blocks. Ours are 256 bytes and
64-byte aligned.

### 3.11 Memory bandwidth

All cores read from the same DRAM/L3. Once bandwidth saturates, adding cores
does not help. Our analysis streams ~90 MB for `large`, so it is
bandwidth-bound; that is the main reason efficiency < 100%.

---

## 4. Repository map - what to open and in what order

```
src/common.h, common.c    read once: dataset_t { count, rolls, marks }, dataset_load()
src/stats.h,  stats.c     the eight statistics, tie rules, Top 10, merge, finalize
src/output.h, output.c    canonical printf + TIMING line on stderr
src/sequential.c          the baseline (Hamza's part, but read it first)
src/openmp.c              threads + reduction + padding (Hamza's part)
src/mpi.c                 YOUR main file
src/hybrid.c              YOUR second file
src/gen_students.c        provided generator, never edit
Makefile                  build targets
scripts/lib.sh            how mpirun and flags are chosen
scripts/check_correctness.sh
scripts/run_benchmarks.sh
scripts/summarize_results.py
scripts/make_plots.py
report/report.md          the submitted report
docs/DESIGN_DECISIONS.md  why every choice was made
docs/VIVA_PREP.md         66 Q&A
```

**Reading order for you:** `stats.h` → `stats.c` → `common.h` → `mpi.c` →
`hybrid.c` → `openmp.c` → `scripts/run_benchmarks.sh` → `report/report.md`.

---

## 5. Build and run - exact commands

### 5.1 Linux lab / Colab

```bash
# once
sudo apt-get update
sudo apt-get install -y build-essential openmpi-bin libopenmpi-dev python3-matplotlib

# build and data
make all
make datasets-small          # 100k
make datasets-medium         # 1M
make datasets-large          # 10M (228 MB, ~10 s)

# run each version
./bin/seq    data/small.csv
OMP_NUM_THREADS=4 ./bin/omp data/small.csv
mpirun --oversubscribe -n 4 ./bin/mpi data/small.csv
OMP_NUM_THREADS=4 mpirun --oversubscribe -n 2 ./bin/hybrid data/small.csv

# as root (Colab) add --allow-run-as-root
```

### 5.2 Windows (this repository was developed on Windows)

Use an **MSYS2 UCRT64** shell; Microsoft MPI provides `mpiexec`:

```bash
export PATH=/ucrt64/bin:$PATH
make all
./tools/mpirun -n 4 ./bin/mpi data/small.csv
OMP_NUM_THREADS=4 ./tools/mpirun -n 2 ./bin/hybrid data/small.csv
```

The Makefile chooses the real `mpicc`/`mpirun` when present; otherwise it uses
`tools/mpicc` (GCC + `-lmsmpi`) and `tools/mpirun` (drops Open-MPI-only flags).

### 5.3 Verify

```bash
make correctness            # 36 diffs, exit 0 only if all pass
DATASETS="small medium large" bash scripts/check_correctness.sh
./tools/mpirun -n 3 ./bin/mpi data/small.csv   # uneven division
```

### 5.4 Benchmark and graphs

```bash
make bench                  # 5 runs × 13 configurations × 3 datasets
make summarize
make plots
make machine-info
make report
make package GROUP=Group-01
```

---

## 6. Your tasks, step by step (the order you should learn them)

### Task 1 - Read the shared stats API

Open `src/stats.h`. Know by heart:

* `stats_t` fields (students, total_sum, subject_sum[5], subject_pass[5],
  passed, failed, high, low, top[10]).
* `stats_add_row()` does everything for one student.
* `stats_offer_top()` inserts into the sorted Top 10.
* `stats_merge()` merges sums + aggregates.
* `stats_finalize()` divides once and fills `results_t`.

If you cannot explain `top_is_better`, stop and study `stats.c` lines around it:
`total` first, then smaller `roll`.

### Task 2 - Derive the uneven split on paper

For `n = 100000`, `p = 3`:

```
base = 33333, rem = 1
rank 0: 33334 rows, displacement 0
rank 1: 33333 rows, displacement 33334
rank 2: 33333 rows, displacement 66667
```

Check: 33334+33333+33333 = 100000; 66667+33333 = 100000. For marks,
counts ×5 and displacements ×5. Do this for p=7 and convince yourself.

### Task 3 - Understand the scatter buffers

* `ds.rolls` is `int[n]`; scatter counts are rows, displacements are rows.
* `ds.marks` is `unsigned char[5n]`; scatter counts are `rows*5`, displacements
  are `disp*5`.
* Receiving buffers: `my_rolls` (`int[my_rows]`), `my_marks`
  (`unsigned char[5*my_rows]`).

### Task 4 - Trace the analysis loop

```c
for (int i = 0; i < my_rows; i++)
    stats_add_row(&st, my_rolls[i], my_marks + (size_t)i * 5);
```

Each rank updates only its private `st`. There is no synchronization here -
that is the point of distributed memory.

### Task 5 - Pack the sums correctly

`SUM_SLOTS = 14`:

```
0 students
1 total_sum
2..6 subject_sum[0..4]
7..11 subject_pass[0..4]
12 passed
13 failed
```

Always `MPI_LONG_LONG`. One reduce, not fourteen calls (fewer latencies).

### Task 6 - Reduce extremes

```c
int hp[2] = {st.high.mark, st.high.loc};
MPI_Reduce(hp, gh, 1, MPI_2INT, MPI_MAXLOC, 0, MPI_COMM_WORLD);
```

and `MPI_MINLOC` for the low pair. Sentinels come from `stats_init`
(`-1/INT_MAX` and `101/INT_MAX`). Know why they cannot win.

### Task 7 - Gather Top 10 and merge at rank 0

`local_top[20]` is ten `(roll,total)` pairs, unused slots `(-1,-1)`.
`MPI_Gather(..., 20, MPI_INT, ...)`. Rank 0 loops over all `size*10` entries and
calls `stats_offer_top` for valid rolls. Then `stats_finalize` + `output_print`.

### Task 8 - Timing

* `t_start` before rank 0 reads.
* After both scatters: `MPI_Barrier`, then `t_read`; read time =
  `t_read - t_start` on rank 0.
* `a_start` after the barrier; after gather `a_end`;
  `local_analysis = a_end - a_start`.
* `MPI_Reduce(MPI_MAX)` to send the slowest time to rank 0.
* Print `Time(analysis)` with the max; TIMING line to stderr.

### Task 9 - Hybrid: request the right thread level

```c
MPI_Init_thread(&argc, &argv, MPI_THREAD_FUNNELED, &provided);
```

Check `provided`; warn if lower. Then distribute exactly as MPI, run an OpenMP
region on `my_rows`, merge threads to `st`, and only then call the collectives
on the master thread.

### Task 10 - Test every process count

```bash
for p in 1 2 3 4 5 7 8; do
  ./tools/mpirun -n $p ./bin/mpi data/small.csv 2>/dev/null | head -1
done
```

All must print `Students: 100000`. Then run the full correctness script.

On 3 December 2026 the odd counts 3, 5 and 7 were also run on the small dataset; each printed `Students: 100000`.

---

## 7. Exact files you should edit

| File | Your responsibility |
|---|---|
| `src/mpi.c` | yes - full ownership |
| `src/hybrid.c` | yes - full ownership |
| `docs/GUIDE_Sajidullah_4995.md` | yes - keep your notes here |
| `report/report.md` | jointly; you own Discussion Q2-Q4 and the design diagram text |
| `src/stats.c` | only by agreement with Hamza; every version depends on it |
| `src/openmp.c` | review only; Hamza owns |
| `scripts/run_benchmarks.sh` | review; add process counts if needed |

Never edit `src/gen_students.c`. Never change the output format in
`src/output.c` without re-running the full correctness suite.

---

## 8. Code walkthrough - `src/mpi.c`

### 8.1 Initialization and arguments

```c
MPI_Init(&argc, &argv);
MPI_Comm_rank(MPI_COMM_WORLD, &rank);
MPI_Comm_size(MPI_COMM_WORLD, &size);
```

Every command-line argument is passed to MPI first; after `MPI_Init` the program
arguments are still in `argv`.

### 8.2 Rank 0 reads, everyone learns n

```c
if (rank == 0) { dataset_load(...); n = ds.count; }
MPI_Bcast(&n, 1, MPI_LONG_LONG, 0, MPI_COMM_WORLD);
```

Only rank 0 has a real dataset; `n` must be broadcast before anyone can compute
counts. If loading failed, `n = -1` and every rank exits cleanly together.

### 8.3 Counts and displacements

```c
long long base = n / size;
int rem = (int)(n % size);
counts[r] = (int)(base + (r < rem ? 1 : 0));
displs[r] = (int)((long long)r * base + (r < rem ? r : rem));
mcounts[r] = counts[r] * 5;
mdispls[r] = displs[r] * 5;
```

`int` is safe for 10^7 rows. `long long base` prevents `r*base` overflow in the
multiplication before the cast (10^7 fits anyway, but this is defensive).

### 8.4 Scatter

```c
MPI_Scatterv(rank == 0 ? ds.rolls : NULL, counts, displs, MPI_INT,
             my_rolls, my_rows, MPI_INT, 0, MPI_COMM_WORLD);
MPI_Scatterv(rank == 0 ? ds.marks : NULL, mcounts, mdispls,
             MPI_UNSIGNED_CHAR, my_marks, my_rows*5, MPI_UNSIGNED_CHAR, 0,
             MPI_COMM_WORLD);
```

`sendbuf` may be `NULL` on non-root ranks; only root's counts/displacements/
buffer are read. A rank with `my_rows == 0` still allocates one element so the
pointer is valid.

### 8.5 Timer boundaries

```c
MPI_Barrier(MPI_COMM_WORLD);
double t_read = MPI_Wtime();
double read_time = (rank == 0) ? (t_read - t_start) : 0.0;
double a_start = MPI_Wtime();
```

Barrier = "everybody has all the data". Read time includes reading, parsing and
scattering (rank 0's view). Analysis starts here.

### 8.6 Local analysis

`stats_add_row` updates sums, passes, extremes, and Top 10. It is exactly the
function the sequential version uses, so the per-row logic cannot drift.

### 8.7 Reductions

The 14-slot packed reduce avoids 14 separate collectives. Sentinel pairs:
`st.high = {-1, INT_MAX}`, `st.low = {101, INT_MAX}`. MAXLOC/MINLOC ignore a
rank that has no rows unless every rank is empty.

### 8.8 Gather and merge

Each rank has at most 10 candidates. The root sees `size*10`; it re-offers them
into a fresh `stats_t`. The merge is deterministic because the comparison is a
total order. Printing is inside `if (rank == 0)`.

### 8.9 Final timing

```c
double local_analysis = a_end - a_start;
MPI_Reduce(&local_analysis, &analysis, 1, MPI_DOUBLE, MPI_MAX, 0, comm);
```

The slowest rank is the honest wall-clock cost; averaging would hide a straggler
caused by uneven division or scheduling. The final reduction itself is not
inside the measured interval (it happens after `a_end`).

### 8.10 Cleanup

Every rank frees its distribution arrays; rank 0 also frees `all_top` and the
dataset. Then `MPI_Finalize()`.

### 8.11 `src/hybrid.c` differences

* `MPI_Init_thread` instead of `MPI_Init`; check `provided`.
* After the scatter/barrier, define `nthreads = omp_get_max_threads()` (bounded
  by `MAX_THREADS`).
* A single `#pragma omp parallel` region with reductions and padded
  `g_locals[tid]`; the loop is `omp for` over `my_rows`.
* Merge `g_locals` into `st` (OpenMP merge), then run **the same** 14-slot
  reduce, MAXLOC/MINLOC, gather, and timing reduce as `mpi.c`.
* No MPI call is inside the parallel region → `MPI_THREAD_FUNNELED` is valid.

---

## 9. Your partner's parts - how to explain them

### 9.1 The reader (`src/common.c`)

One `fread` of the whole file into a buffer. The header is skipped if the first
seven bytes are `roll_no`. Each line is parsed with `scan_uint` (hand-written
digits → int); `memchr` finds newlines. Arrays grow geometrically from an
estimate of `file_size/16`. `rolls` is `int*`, `marks` is `unsigned char*` with
five bytes per student. Malformed rows are skipped and counted; the parser
accepts LF and CRLF. The important promise to you: **every rank's slice is an
exact copy of bytes from this one parse**, so no version sees different data.

### 9.2 The statistics (`src/stats.c`)

* `stats_init` sets sentinels and invalid Top-10 slots.
* `stats_add_row` loops over five marks: sums, subject pass counts, all-pass
  check, and calls `stats_add_aggregates`.
* `stats_add_aggregates` updates high/low with `(mark, roll*10+subject)` and
  offers the integer total to the Top 10.
* `stats_offer_top` keeps ten entries sorted by (total desc, roll asc).
* `stats_merge_aggregates` is what OpenMP/MPI merge with.
* `stats_finalize` divides once; output shows 4/4/2/2 decimals.

### 9.3 The sequential version

Read → `stats_add_row` for every row → finalize → print. No parallelism. It is
the oracle. Its only subtlety is that it is already cache-friendly (contiguous
arrays, one pass).

### 9.4 OpenMP (`src/openmp.c`)

One fork-join region. `omp for schedule(static)` over rows. A 14-variable
`reduction(+:...)` for sums/counts. Extremes and Top 10 in `g_locals[tid]`
padded to 256 bytes and 64-byte aligned (false-sharing prevention enforced by
`_Static_assert`). After the join, merge blocks into `stats_t` and fill the
reduced sums. If asked "why no critical section?", answer: private accumulation
then one merge; a critical section would serialize 10^7 iterations.

### 9.5 Output (`src/output.c`)

Nine canonical lines + `TIMING` on stderr. The only line allowed to vary is
`Time(analysis):`. This is why correctness can use `diff`.

### 9.6 Scripts

`check_correctness.sh` runs the baseline and 36 configs, strips one line, diffs,
logs to `results/correctness/`, exits non-zero on failure.
`run_benchmarks.sh` runs each config five times, captures stderr, appends every
run to `raw_timings.csv`. `summarize_results.py` takes medians and computes
S/E. `make_plots.py` draws four PNGs. If you can explain the columns of
`raw_timings.csv`, you can explain the whole measurement story.

---

## 10. Correctness verification - what exactly happens

1. `bin/seq` output → baseline (timing line removed).
2. Each parallel run → output → `sed '/^Time(analysis):/d'`.
3. `diff` must be empty. Not "close": identical bytes.
4. Configurations: OpenMP 1/2/4/8; MPI 1/2/4/8; hybrid 1×8/2×4/4×2/8×1.
5. Uneven division is additionally checked manually with p = 3, 5, 7.
6. Independent oracle: NumPy recomputation matched `medium` and `large`.
7. Logs: `results/correctness/*.out`, `*.err`, `*.diff`.

If a diff fails: rebuild first (`make all`), look at the first differing line,
then at the per-thread/per-rank merge logic for that statistic. The most common
real bug is a Top-10 tie or a wrong scatter displacement - both produce a
single-line difference near the top of the list.

---

## 11. Timing, speedup, efficiency, Amdahl

### 11.1 What is measured

```
read:     file open + fread + parse (+ scatter for MPI/hybrid)
analysis: statistics + all collectives (barrier before start)
total:    read + analysis
```

`Time(analysis)` printed on stdout; `TIMING read=... analysis=... total=...` on
stderr. Five runs per configuration, median in `summary.csv`, every run in
`raw_timings.csv`.

### 11.2 Formulas

```
S(p) = T1 / Tp
E(p) = S(p) / p × 100%
p_hybrid = processes × threads
```

`T1` is the **sequential analysis** median on the same dataset. Speedup is never
computed from total time; the report also shows the total-time ceiling
separately.

### 11.3 Amdahl inversion

From `Tp = T1 (f + (1−f)/p)`:

```
S = 1 / (f + (1−f)/p)
f = (1/S − 1/p) / (1 − 1/p)
```

Plug measured S(8) from `results/summary.csv`. Example with S(8)=4.0:
`f=(0.25−0.125)/(0.875)=0.143` → about 14% serial. Explain that this `f`
lumps together read/merge/collective overhead, so it is an *effective* serial
fraction, not one line of code.

### 11.4 Reading the tables

For each dataset, compare:

* read time across versions → scatter cost is `mpi_read − seq_read`;
* analysis time → parallel quality;
* total time → user-visible improvement;
* read share = read/total → why total speedup is capped.

---

## 12. Common bugs and exact fixes

| Symptom | Cause | Fix |
|---|---|---|
| Hang at startup | different collectives on different ranks | all ranks must execute the same sequence; only printing is conditional |
| Wrong `Students` count in MPI | counts/displacements off by one | recompute `base/rem`; recall first `rem` ranks get +1; displacement `r*base+min(r,rem)` |
| Garbage marks | forgot `*5` for marks counts/displacements | multiply both; receive `my_rows*5` |
| Highest mark wrong | sentinel `mark=0` instead of `-1` for max | use `-1`; a rank with no rows must not win |
| Tie picks wrong student | compared floats or used rank ordering | compare `(mark, loc)`; MAXLOC returns smallest loc on tie |
| Top 10 missing entries | merged only rank 0's list | gather all ranks, offer every valid pair |
| `Passed/ Failed` mismatch | passed/failed updated twice per row | exactly one of the two per student |
| Hybrid hangs | MPI called by non-master thread, or collective inside `omp for` | move all MPI after the parallel region |
| Wrong thread level | used `MPI_Init` then relied on multiple threads | use `MPI_Init_thread(FUNNELED)`; warn if `provided` lower |
| Timing too small | timer started after scatter or stopped before gather | follow §8.5 and §8.9 exactly |
| Different output only in hybrid | per-thread blocks not merged / stale blocks | init every `g_locals[tid]` inside the region; merge `nthreads` blocks |
| Windows path issues | MSYS path passed to mpiexec | run from repo root or use `tools/mpirun` |

---

## 13. Viva questions specifically about your parts (with answers)

**Q1. Why does rank 0 read instead of every rank reading its own block?**
It keeps one parser and one copy of the truth; it demonstrates data
distribution as a real communication cost; it matches the project's preferred
strategy. The cost is a serial read plus scatter, which we report honestly.

**Q2. What is scattered exactly?**
The `int` roll array (one int per row) and the `unsigned char` marks array
(five bytes per row). Two Scatterv calls because the element types differ.

**Q3. Why two scatter calls instead of a derived datatype?**
A derived type would pack roll+marks contiguously and require a new type with
extents; two plain scatters are simpler, portable and fast, and the project
asks for the marks count/displacement arithmetic (×5) to be understood.

**Q4. How do you handle p not dividing n?**
`base=n/p`, `rem=n%p`; the first `rem` ranks get one extra row; displacements
follow. Tested with p=3,5,7.

**Q5. What if p > n?**
Some ranks get zero rows. Their sentinels cannot win, they contribute zero to
sums, and their Top-10 entries are invalid and ignored. The code allocates a
one-element buffer so pointers are valid.

**Q6. Why `MPI_2INT` for extremes?**
The pair is two ints: mark and location. MAXLOC/MINLOC are predefined for
`MPI_2INT`; using it avoids a custom reduction operator.

**Q7. Why is the reported analysis time the slowest rank's?**
Because the program is only as fast as its slowest worker; a straggler delays
the gather. `MPI_Reduce(MPI_MAX)` gives that number.

**Q8. Why a barrier before the timer?**
Otherwise rank 0 could start timing while other ranks are still receiving, so
"analysis" would secretly include distribution.

**Q9. Why not let every rank print?**
Duplicated output breaks the canonical format and diff; the result is global,
rank 0 owns it.

**Q10. Why `MPI_THREAD_FUNNELED`?**
Only the master thread calls MPI (after the join), so the weaker level is
sufficient and cheaper. MULTIPLE would allow concurrent calls we do not make.

**Q11. How do you know the merge is deterministic?**
The comparison is a total order: total marks descending, then roll ascending.
No two students share a roll, so no ambiguity.

**Q12. Where is the communication cost?**
Scatter in read time; reduce/gather/barrier in analysis; process startup outside
the timers but visible in wall-clock runs. Compare MPI vs OpenMP at equal p.

---

## 14. Viva questions for the whole project

1. What eight statistics are printed, in what order?
2. Why `long long` for sums but `unsigned char` for marks?
3. Why is division done only at the end?
4. What are the tie rules for highest, lowest and Top 10?
5. How does correctness avoid being fooled by shared bugs?
6. What does the TIMING line contain and why on stderr?
7. Why is speedup computed from analysis time, not total?
8. What is the serial fraction and how did you estimate it?
9. Why does read time not scale?
10. Why is efficiency below 100% even with 8 threads?
11. What would change on a 2-core Colab machine?
12. What is the difference between MPI ranks and OpenMP threads here?

(Answers: see `docs/VIVA_PREP.md`, sections A and D.)

---

## 15. Model long answers (practice out loud)

**"Explain the MPI version end to end."**
Rank 0 loads the CSV with the shared reader; the row count is broadcast. All
ranks compute the uneven split and receive their roll/mark blocks with two
`Scatterv` calls. After a barrier, each rank runs the shared `stats_add_row` on
its private slice. Fourteen long-long sums are reduced with `MPI_SUM`; the
extremes are reduced as `(mark, location)` pairs with `MAXLOC`/`MINLOC`; each
rank's Top 10 is gathered and merged at rank 0 with a total order. Rank 0
finalizes and prints. Read time includes the scatter; analysis is the slowest
rank's time, obtained with `MPI_MAX`.

**"Why is your speedup not 8×?"**
Three measured reasons: a serial read/distribute phase excluded from S(p) but
limiting total time; a memory-bandwidth-bound analysis on one machine; and
parallel overhead (merge, collectives, startup). Amdahl's inversion of the
measured S(8) gives the effective serial fraction, and the read-share graph
shows the ceiling.

**"Why might MPI be slower than OpenMP on one laptop?"**
MPI pays copies and collectives plus process startup, while threads share the
same arrays and cache hierarchy. On real cluster nodes MPI is necessary; on one
machine it adds cost without adding hardware.

**"How is the Top 10 correct in parallel?"**
Every global top student is in the local top of their partition; otherwise ten
students there beat them and would also beat them globally. So gathering ten
per rank and merging with the exact tie order is sufficient.

**"What did you personally verify?"**
All process counts 1-8 including uneven 3/5/7, the 36-config diff suite, the
independent NumPy oracle on medium and large, the hybrid thread-level check,
and the timing boundaries by comparing MPI vs OpenMP at equal p.

---

## 16. Final checklist before submission

- [ ] `make clean && make all` succeeds with no warnings.
- [ ] `make correctness` → 36 passed, 0 failed.
- [ ] `results/raw_timings.csv` has every run (not just medians).
- [ ] `make summarize` regenerated `summary.csv` and tables.
- [ ] `make plots` produced four PNGs.
- [ ] `results/machine_info.txt` is current.
- [ ] `report/report.pdf` opens and references all four graphs.
- [ ] `docs/GUIDE_Sajidullah_4995.md` (this file) is present.
- [ ] `make package GROUP=...` ZIP excludes `data/*.csv` and `bin/`.
- [ ] You can derive the uneven split and the Amdahl inversion on paper.
- [ ] You can explain the partner's OpenMP code without notes.

---

## 17. What to demo live (your 5 minutes)

1. `./bin/seq data/medium.csv | sed '/Time(analysis)/d' > /tmp/a`
2. `OMP_NUM_THREADS=8 ./bin/omp data/medium.csv | sed '/Time(analysis)/d' > /tmp/b`
3. `mpirun -n 8 ./bin/mpi data/medium.csv | sed '/Time(analysis)/d' > /tmp/c`
4. `OMP_NUM_THREADS=4 mpirun -n 2 ./bin/hybrid data/medium.csv | sed '/Time(analysis)/d' > /tmp/d`
5. `diff /tmp/a /tmp/b && diff /tmp/a /tmp/c && diff /tmp/a /tmp/d`
6. Show `results/graphs/speedup_large.png` and `read_vs_analysis_stacked.png`.

Narrate: "same bytes, different memory model; the timing line is the only
difference; here is where the time goes."

---

## 18. If the speedup is poor, say this

"We measured it carefully: five runs, median, analysis time separated from
read time. The read/parse/scatter phase is serial and for `large.csv` it is the
larger part of total time, so total speedup is capped. The analysis itself is
memory-bandwidth-bound on one machine, and Amdahl's inversion of S(8) gives an
effective serial fraction of about [value]. That is an honest result: the
parallel version is faster, but not 8×, and the graphs show exactly why. We did
not tune the benchmark to look better."

Never claim more than you measured. A carefully explained 4× beats an
unexplained 8× in the rubric.

---

## 19. Explaining AI/learning honestly

"I used an AI coding assistant to help scaffold and draft code and
documentation, under my direction. I reviewed every line in my parts, ran the
correctness suite, and can derive the scatter math, the reductions and the
timing rules on the board. The disclosure is in
`docs/INTEGRITY_AND_AI_USE.md`; our course policy is [state it]."

Then immediately offer to explain something concrete - the scatter formula or
the MAXLOC tie rule - so the conversation moves from disclosure to competence.

---

## 20. Mini glossary

| Term | One-line meaning |
|---|---|
| rank | index of a process in a communicator |
| size | number of processes in a communicator |
| communicator | group of processes + context (`MPI_COMM_WORLD`) |
| collective | operation all ranks must call together |
| scatter | distribute different chunks from root to ranks |
| gather | collect chunks from ranks to root |
| reduce | combine one value per rank into one |
| MAXLOC | reduce `(value,index)` pairs, largest value, smallest index on tie |
| broadcast | send the same value from root to all |
| barrier | wait until all ranks arrive |
| blocking | call returns when the local operation is complete |
| thread level | how many threads may call MPI (SINGLE/FUNNELED/SERIALIZED/MULTIPLE) |
| shared memory | all threads access one address space |
| distributed memory | private address spaces, messages only |
| false sharing | different variables on one cache line written by different cores |
| cache line | 64-byte transfer unit between cache and memory |
| speedup | T1 / Tp |
| efficiency | speedup / p × 100% |
| Amdahl | S ≤ 1/(f + (1−f)/p) |
| serial fraction | effective non-parallel share of the work |
| bandwidth-bound | performance limited by memory transfer rate, not compute |
