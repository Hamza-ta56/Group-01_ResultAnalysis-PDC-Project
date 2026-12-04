# Viva Preparation - 66 Questions with Model Answers

Shared question bank for both members. Answers are written as you should speak
them: short first sentence, then the reason, then the project evidence.

---

## A. Conceptual questions (22)

### A1. What is the difference between parallel and distributed computing?

Parallel computing uses multiple workers that can share memory to solve one
problem; distributed computing uses independent processes with private memory
that communicate by messages. In this project `bin/omp` is parallel (threads in
one address space) and `bin/mpi` is distributed (rank 0 scatters rows; every
rank owns only its slice). The hybrid combines both: MPI between processes,
OpenMP inside each process.

### A2. Shared vs distributed memory - what changes for the programmer?

With shared memory you access the same array from every thread; correctness
depends on not racing. With distributed memory each process has its own copy;
you must explicitly send and receive data, and you must think about which
process owns which rows. Our `mpi.c` shows this: after `Scatterv`, the analysis
loop only reads `my_marks`, never `ds.marks`.

### A3. What is the fork-join model?

The master thread forks a team at `#pragma omp parallel`, the team executes the
work-sharing region, and the team joins at the closing brace, leaving one
thread. In `openmp.c` there is exactly one parallel region around the analysis
loop; merging and printing happen after the join.

### A4. What is a race condition? Give an example from this project.

Two threads access the same location, at least one writes, without
synchronization; the result depends on timing. If all threads executed
`g_passed++` on one shared variable, the read-modify-write could interleave and
lost updates would make `Passed/ Failed` wrong. We avoid it with a reduction,
which gives each thread a private copy combined at the end.

### A5. What is a reduction?

An OpenMP clause that creates a private copy of a variable per thread, combines
the copies with an operator (`+` here) at the end of the region. In
`openmp.c`: students, total marks, five subject sums, five subject pass counts,
passed and failed - fourteen additions, no locks.

### A6. Why not use `critical` or `atomic` in the loop?

They serialize threads on a shared cache line. With ten million iterations, the
contention cost is larger than the work itself. Our design accumulates into
private reduction copies and padded per-thread structures and merges once,
which is O(threads) synchronization instead of O(rows).

### A7. What is false sharing?

Two threads write different variables that happen to live in the same 64-byte
cache line. Coherence invalidates the line for the other core on every write, so
the line ping-pongs even though there is no logical sharing. We pad each
per-thread stats block to 256 bytes and align the array to 64 bytes; the static
assert enforces the multiple-of-64 size.

### A8. What are rank, size and communicator?

A communicator is a group of processes plus a context; `MPI_COMM_WORLD` is the
default group of all processes. Rank is the process's index in that group
(0..size−1); size is the number of processes. In `mpi.c`, rank 0 reads and
prints; every rank uses `rank` to compute its row block and `size` to compute
the split.

### A9. How would `MPI_Send`/`MPI_Recv` implement a scatter?

Rank 0 would loop over ranks and send each block to the destination with a tag,
and each rank would post a matching receive. It works but is error-prone (tags,
buffer sizes, ordering, deadlock) and does not scale as well. `MPI_Scatterv` is
the library's optimized collective for exactly this pattern; we use it and
explain the point-to-point equivalent in viva.

### A10. What does `MPI_Scatterv` do and why "v"?

It sends a different number of elements to each rank, with per-rank counts and
displacements. We need "v" because 10,000,000 rows do not divide evenly by every
process count. A plain `Scatter` would require equal counts and padding.

### A11. What does `MPI_Reduce` do?

Combines each rank's value into one result on the root using an operation. We
use `MPI_SUM` for the fourteen long-long sums/counts, `MPI_MAXLOC` and
`MPI_MINLOC` for extremes, and `MPI_MAX` for the slowest-rank time. Only the
root needs the result, so `Reduce` (not `Allreduce`) is enough.

### A12. What does `MPI_Gather` do here?

Every rank sends its local Top 10 (ten `(roll,total)` pairs, 20 ints) to rank 0.
Because the count is fixed, plain `Gather` works; unused slots are filled with
roll −1 and ignored at the root.

### A13. How do `MPI_MAXLOC`/`MPI_MINLOC` work and how do they implement the tie rule?

They reduce pairs. MAXLOC picks the largest first element and, among equal
first elements, the smallest second element. We use `(mark, roll*10+subject)`,
so on a mark tie the smaller location wins - exactly the project rule. MINLOC
is the same for the smallest mark. Sentinels are `(-1, INT_MAX)` and
`(101, INT_MAX)`.

### A14. What is hybrid programming and why use it?

MPI between nodes/processes and OpenMP within a node/process. It reduces the
number of MPI processes (less communication and startup cost) while still using
all cores. Our hybrid runs the same MPI distribution, then each rank forks an
OpenMP team over its local rows.

### A15. What is `MPI_THREAD_FUNNELED`?

The MPI implementation is told that only the thread that called
`MPI_Init_thread` (the master) will make MPI calls. That is exactly our
pattern: all collectives are after the OpenMP join. It is cheaper and simpler
than `MPI_THREAD_MULTIPLE`, which would allow concurrent calls from any thread.

### A16. Why does only rank 0 print?

The result is global and single-valued; if every rank printed, stdout would
contain p copies, breaking diff-based correctness and the canonical format.
Rank 0 owns the reduced values, so it prints once.

### A17. How is uneven division handled?

`base = n/p`, `rem = n%p`. Rank r gets `base + (r < rem ? 1 : 0)` rows; its
displacement is `r*base + min(r, rem)`. For marks the counts and displacements
are multiplied by five. Example: n=10, p=3 → counts 4,3,3; displacements 0,4,7.

### A18. Why is the parallel Top 10 correct with only ten candidates per worker?

If a student is in the global Top 10 but not in the worker's local Top 10, then
ten students in the same worker partition are better, and they would also beat
them globally - contradiction. So ten candidates per partition are sufficient;
the root merges all local lists with the total order (total desc, roll asc).

### A19. How is the highest/lowest tie broken?

First occurrence = smallest roll; if the same student ties in several subjects,
the lower subject number. Packing `location = roll*10 + subject` and preferring
the smaller location implements both. In MPI, MAXLOC/MINLOC return the smallest
location among equal marks.

### A20. Why `long long` for sums?

Ten million students × five subjects × 100 = 5×10^9, which overflows a 32-bit
signed int (max 2.1×10^9). `stats_t` stores sums and counts as `long long`;
marks themselves stay `unsigned char`.

### A21. Why is the average computed at the end?

Integer accumulation is exact and order-independent. Dividing once at the end
avoids accumulating floating-point rounding and keeps all four versions
bit-identical. `stats_finalize` performs the only divisions.

### A22. What is the difference between speedup and efficiency?

Speedup `S(p) = T1/Tp` says how many times faster; efficiency
`E(p) = S(p)/p × 100%` says how well the workers are used. S(8)=6 means 6×
faster; E=75% means 75% of the ideal 8× was achieved.

---

## B. Code walkthrough questions (12)

### B1. Walk me through what happens when I run `bin/mpi data/large.csv`.

`MPI_Init`; rank/size. Rank 0 calls `dataset_load`, which reads the file into a
buffer, parses 10^7 rows into `rolls[]` and 5-byte `marks[]`. The count is
broadcast. All ranks compute counts/displacements. Two `Scatterv` calls send
roll blocks and mark blocks. A barrier ends the read phase. Each rank runs
`stats_add_row` over its block. Fourteen sums are reduced; MAXLOC/MINLOC reduce
the extremes; a `Gather` collects Top 10s. Rank 0 merges, finalizes, prints and
emits the TIMING line. `MPI_Finalize`.

### B2. Where exactly does the analysis timer start and stop in MPI?

It starts immediately after `MPI_Barrier` (all ranks aligned, all data
received) and stops after `MPI_Gather`, before the final timing reduction. That
makes it include all data communication for the analysis, as required.

### B3. How does `bin/omp` avoid races on `g_passed`?

The reduction clause makes `g_passed` private per thread inside the region; each
thread increments its own copy; OpenMP adds the copies at the join. No two
threads touch the same variable during the loop.

### B4. What is in `padded_stats_t` and why?

`stats_t agg` (extremes + Top 10 used) plus a pad calculated as
`64 - sizeof(stats_t)%64`, giving 256 bytes, and the array is aligned to 64.
Thus each thread's block starts on a cache line and owns whole lines.

### B5. Why does OpenMP use `stats_add_aggregates` instead of `stats_add_row`?

`stats_add_row` also updates sums and pass counts, but those are already handled
by reductions. `stats_add_aggregates` updates only the extremes and Top 10, so
there is no duplicate accounting and no race on the sum fields.

### B6. How is the local Top 10 inserted?

`stats_offer_top` scans the ten slots, finds the first slot the candidate beats
(invalid slots always lose), shifts the tail down, inserts. If it does not beat
any slot, it returns. The array stays sorted by total descending, roll
ascending.

### B7. How does rank 0 assemble the final stats?

It copies the 14 reduced values into a fresh `stats_t`, copies the reduced
high/low pairs, then offers every valid `(roll,total)` from every rank's Top 10.
`stats_finalize` converts sums to doubles and fills `results_t`; `output_print`
formats it.

### B8. Where is the CSV header skipped and how are malformed rows handled?

In `dataset_load`: if the first seven bytes are `roll_no`, skip to the first
newline. Each data line is parsed with `scan_uint`; a missing comma, non-digit,
wrong field count, roll ≤ 0 or mark outside 0..100 marks the line malformed. It
is skipped, counted, and at most ten warnings are printed, with a final total.

### B9. Why does the reader allocate `file_size/16` rows up front?

The average generated row is about 20 bytes, so this estimate is below the final
count; growth is geometric and rare. It avoids a large number of reallocations
for 10^7 rows while not over-allocating too much.

### B10. How is `location` decoded for printing?

`roll = loc / 10; subject = loc % 10`. For example loc 390111 → roll 39011,
subject 1. `stats_finalize` stores these into `results_t` for the printer.

### B11. What happens if a rank receives zero rows?

Its local stats stay at the sentinels `(-1, INT_MAX)` and `(101, INT_MAX)`; its
Top 10 is all −1. SUM contributes zero, MAXLOC/MINLOC cannot pick its
sentinels unless every rank is empty, and the gather entries are ignored. So no
special branch is needed.

### B12. Where is the timing line produced and why on stderr?

`output_print_timing` writes `TIMING read=... analysis=... total=...` to
stderr. stdout stays canonical for diff; stderr is parsed by the benchmark
script. The `Time(analysis):` line stays on stdout because the project format
requires it, and correctness deletes exactly that line.

---

## C. Troubleshooting questions (10)

### C1. `mpicc: command not found`.

Open MPI development package is missing: `apt install openmpi-bin
libopenmpi-dev`. On Windows, use MSYS2 with MS-MPI and the `tools/mpicc`
wrapper (the Makefile falls back to it automatically).

### C2. `mpirun` refuses to run as root.

Open MPI blocks root by default; add `--allow-run-as-root`. Our `scripts/lib.sh`
detects uid 0 and adds it. On Colab this is always needed.

### C3. `not enough slots available`.

You asked for more processes than slots. Add `--oversubscribe` (Open MPI), which
our scripts add automatically when they detect Open MPI.

### C4. OpenMP still uses 8 threads when I set `OMP_NUM_THREADS=4`.

The variable must be in the environment of the process, not only in your shell
history: `OMP_NUM_THREADS=4 ./bin/omp ...`. Check with
`omp_get_max_threads()` if in doubt. Also note that a nested parallel region or
a runtime default can override it.

### C5. One parallel version differs by one line.

Run `make correctness` to see the diff and the dataset/configuration. Usual
causes: a stale binary (rebuild), edited `stats.c` in one place only, or
comparing outputs that still contain the timing line. The script strips exactly
`^Time(analysis):`.

### C6. `data/small.csv` is missing.

The datasets are not committed. Run `make datasets-small` (or all three). The
generator is deterministic, so your file will match ours.

### C7. The program says "cannot open" but the file exists.

Check the working directory; the path is relative. On Windows, run from the
repository root or use a full path with forward slashes. The reader reports the
OS error (`strerror`).

### C8. MPI program hangs.

Almost always mismatched collectives: one rank takes a different branch. Our
program has no rank-dependent branches around collectives (only `if (rank==0)`
around printing), so a hang usually means a stale binary or a broken launch
environment. Use `mpirun -n 1` to isolate.

### C9. Valgrind/ASan reports a leak.

Rank 0 frees `all_top`; every rank frees the distribution arrays. `dataset_free`
frees the reader arrays. MPI internal allocations may remain at exit; that is
normal. Check that you return through the normal path after `MPI_Finalize`.

### C10. Graphs are missing after `make plots`.

`make_plots.py` needs `results/summary.csv`, which needs
`results/raw_timings.csv`. Run benchmarks and summarization first. Install
matplotlib (`pip install matplotlib` or `apt install python3-matplotlib`).

---

## D. Performance-analysis questions (12)

### D1. Which version is fastest on each dataset, and why?

Fill from `results/summary.csv`: on `large`, OpenMP with 8 threads has the
lowest analysis time; MPI is close but pays scatter/collect and process startup;
hybrid is between them depending on the split; sequential is slowest. On
`small`, differences are a few milliseconds and dominated by process startup
and timer resolution, so the ranking is not meaningful.

### D2. Why is speedup lower than ideal?

Three reasons with evidence: (1) the read phase is serial and excluded from
S(p) but it caps total time; (2) the analysis is memory-bandwidth-bound - cores
compete for the same memory controller; (3) parallel overhead (thread startup,
reduction merge, MPI collectives). Amdahl's law quantifies the serial fraction
from the measured S(p).

### D3. Estimate the serial fraction with Amdahl's law.

For `Tp = T1(f + (1−f)/p)`, rearrange:
`f = (1/S − 1/p) / (1 − 1/p)`.
Using the measured S(8) for OpenMP on `large`, insert the number from
`results/summary.csv`; the report shows the calculation. A positive f of a few
percent explains the gap from 8×.

### D4. How much of MPI time is communication?

Read time includes scatter; analysis includes reduce/gather. Compare
`mpi` read time with `seq` read time on the same dataset: the difference is the
scatter cost. Compare MPI analysis with OpenMP analysis at the same p: the
difference is the collective cost plus process overhead. Both numbers are in
the tables.

### D5. When does MPI become slower than OpenMP on one machine?

When the data is large enough that scattering dominates, or when p is large
enough that collective latency and process startup exceed the saved compute.
On one machine all ranks share memory bandwidth, so MPI has no hardware
advantage over threads; it only adds copies.

### D6. Which hybrid combination works best and why?

From the tables: the combination with the most total workers that still fits the
physical cores, usually 2×4 or 4×2 on an 8-core laptop. 1×8 has the least MPI
overhead; 8×1 is effectively MPI. The best point balances fewer processes
(lower communication) with enough threads per process (full core use).

### D7. Did you observe false sharing, bandwidth or cache effects?

Bandwidth: efficiency falls with p on `large` while the compact layout streams
90 MB per pass. Cache: 5-byte marks and contiguous blocks maximize spatial
locality. False sharing is prevented structurally by padding; to demonstrate
it, remove the pad and compare the 8-thread analysis time - the report explains
the expected effect and cites the code.

### D8. Why can Colab show a small speedup?

Colab usually exposes 2 cores. With p=2 the maximum speedup is 2; process
startup and a serial read of 220 MB dominate even more. Report the core count
and interpret accordingly; that is explicitly allowed by the project document.

### D9. Why does removing the reduction clause break correctness?

Each thread would increment the same shared variable without atomicity; lost
updates make totals and counts too small. The fix is either a reduction or
per-thread copies merged at the end - never a plain shared `++`.

### D10. What happens if both MPI ranks call `MPI_Recv` first?

Neither sends, so both block forever - a deadlock. Correct order matters:
send/receive pairs must match, or use non-blocking calls/collectives. In our
program rank 0 scatters, so the root sends and every rank receives in the same
collective; there is no hand-written ordering to get wrong.

### D11. How does cache coherence relate to shared-memory correctness?

Coherence ensures all cores see a consistent value for a location, but it does
not make read-modify-write atomic. Two threads doing `x++` can still lose an
update. We therefore rely on OpenMP's synchronization (reduction/join), not on
coherence, for correctness. MESI traffic is also why false sharing hurts.

### D12. How does the memory hierarchy affect this workload?

The analysis is a streaming pass over compact arrays: every byte is read once,
so temporal locality is low and spatial locality is high. Performance is
limited by DRAM/L3 bandwidth, not by instruction count. The read and scatter
phases are also memory-bound. That is why 8 threads do not give 8×.

---

## E. Cross-part questions

### For Sajidullah - about Hamza's part (5)

**E1. Explain the CSV reader's lifecycle.**
It opens binary, seeks to get the size, allocates one buffer, reads once,
skips the header if present, parses line by line with `memchr`/`scan_uint`,
grows two arrays geometrically, validates each row, and frees the buffer.
Malformed rows are skipped with warnings.

**E2. Why is the sequential version the reference?**
It has no synchronization and simplest control flow; the statistics rules are
implemented once in `stats.c`. Every parallel version calls the same functions,
so a diff against sequential is a meaningful oracle.

**E3. Explain the OpenMP reduction and merge.**
Fourteen variables are reduced with `+`; extremes and Top 10 live in padded
per-thread blocks; after the join the blocks are merged into one `stats_t`
using the same comparison functions as sequential.

**E4. How does the benchmark script know the times?**
It runs each configuration five times, captures the stderr `TIMING` line,
appends every run to `raw_timings.csv`, and the Python summarizer takes the
median per configuration and computes speedup/efficiency.

**E5. Why are datasets not in the ZIP?**
They are 250 MB and fully reproducible from the fixed-seed generator; the
project document forbids including them.

### For Hamza - about Sajidullah's part (5)

**E6. Walk me through the MPI distribution formula.**
`base=n/p`, `rem=n%p`; counts are `base+1` for the first `rem` ranks; the
displacement of rank r is `r*base + min(r, rem)`; marks multiply counts and
displacements by 5 because each student has five bytes.

**E7. How is the highest mark found across ranks?**
Each rank finds its local `(mark, location)`; `MPI_MAXLOC` on `MPI_2INT` picks
the largest mark and the smallest location on ties; rank 0 decodes the location
into roll and subject.

**E8. How is the parallel Top 10 made correct?**
Each rank keeps its local ten; rank 0 gathers all lists and re-inserts valid
entries with `stats_offer_top`, whose order is total (total desc, roll asc).
The partition argument proves ten per rank are enough.

**E9. Why MPI_THREAD_FUNNELED in the hybrid?**
OpenMP threads never call MPI; all collectives run after the parallel region on
the master. FUNNELED expresses exactly that and is cheaper than MULTIPLE.

**E10. How is the reported MPI analysis time obtained?**
Start after a barrier; each rank measures its own analysis including
collectives; `MPI_Reduce(MPI_MAX)` sends the slowest time to rank 0, which
prints it. Using the max avoids hiding a straggler.

---

## Quick numbers to memorize

* overflow threshold: 10^7 × 5 × 100 = 5×10^9 → needs 64-bit
* cache line: 64 bytes; padded block: 256 bytes
* Top 10 comparison key: total 0..500, then smaller roll
* location: roll×10 + subject
* uneven split: `base=n/p`, `rem=n%p`, first `rem` ranks get one extra
* speedup: S=T1/Tp; efficiency: E=S/p×100; hybrid p=processes×threads
* Amdahl inverse: `f=(1/S − 1/p)/(1 − 1/p)`
* MPI calls used: Init_thread, Comm_rank/size, Bcast, Scatterv, Reduce,
  Gather, Barrier, Wtime, Finalize
