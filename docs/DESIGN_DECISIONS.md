# Design Decisions

Every non-obvious choice in the repository, why it was made, and what the
alternative would have cost. This is viva material: examiners often ask "why
not the other way?".

---

## 1. Why rank 0 reads the file and scatters, instead of every rank reading its own block

**Chosen:** `MPI_Scatterv` from rank 0.

Reasons:

1. It matches the course model of distributed memory: one process owns the
   input, then data is *communicated* to the others. The cost of that
   communication is visible and measurable.
2. The reader (`dataset_load`) is exercised once, so all ranks analyze exactly
   the same bytes. Per-rank file offsets would require a second, subtly
   different parser path (seeking to byte offsets inside a text file), which is
   a classic source of off-by-one bugs.
3. `Scatterv`, counts and displacements are examinable MPI concepts; the
   project explicitly prefers this strategy.

**Cost:** rank 0 needs memory for the whole dataset (~90 MB for `large`) and the
scatter is a serial bottleneck inside read time. This is intentional and is
discussed in the report: read time does not shrink with p.

**Alternative:** every rank opens the file and skips to its block. It removes
the scatter but duplicates parsing and is harder to make exactly equal for
uneven splits.

### Worked example of the uneven split

For `n = 100003` rows and `p = 4` ranks:

```
base = 100003 / 4 = 25000
rem  = 100003 % 4 = 3

rows(0) = 25001
rows(1) = 25001
rows(2) = 25001
rows(3) = 25000

row_offset(0) = 0
row_offset(1) = 25001
row_offset(2) = 50002
row_offset(3) = 75003
```

The first three ranks take the extra row. Mark counts are `rows(r) * 5` and
mark offsets are `row_offset(r) * 5`. Rank 3 therefore starts at mark 375015
and receives 125000 marks. The four row counts sum to 100003, and the last
mark offset plus its count is 500015, which equals `n * 5`.

---

## 2. Why a compact two-array layout (`int rolls[]` + `unsigned char marks[]`)

A beginner layout would be:

```c
typedef struct { int roll; int marks[5]; } student;  /* 24 bytes/student */
```

For 10^7 students that is 240 MB, and the analysis loop touches 24 bytes per
student. The chosen layout is 4 + 5 = **9 bytes per student** (~90 MB) and the
inner loop reads exactly the bytes it needs:

```c
const unsigned char *m = ds.marks + i * 5;
```

* `unsigned char` is enough for 0-100 and keeps five marks in five bytes.
* The rolls array is only needed for Top 10 and location codes; it is separate
  so the hot marks stream is dense.
* The same arrays are scattered directly (`MPI_INT`, `MPI_UNSIGNED_CHAR`) with
  no derived datatype, no packing and no padding rules to explain.

**Trade-off:** a marks-only alternative would save 40 MB but loses roll numbers
needed for ties. Struct-of-arrays beats array-of-structs for this access pattern.

---

## 3. Why `location = roll_no * 10 + subject_number`

The tie rule says: first occurrence = smallest roll; if the same student ties in
two subjects, lower subject number. Both keys are packed into one integer:

```
loc = roll * 10 + subject      (subject 1..5)
```

Because `roll` is at most 10^7, `loc` is at most 100,000,005 - fits in `int`.
Comparing locations is then a single integer comparison, both in C and in MPI.

* highest: `mark` larger; tie → `loc` smaller
* lowest : `mark` smaller; tie → `loc` smaller

Without the code you would have to send a struct of three fields around and
write comparison functions in every version. With it, `MPI_2INT` plus
`MPI_MAXLOC`/`MPI_MINLOC` implements the rule natively.

Decoding for output: `roll = loc / 10`, `subject = loc % 10`.

---

## 4. Why Top 10 compares integer totals, not floating averages

Floating-point averages such as 84.8 can be represented as 84.799999... and two
students with the same five marks can compare inconsistently depending on
rounding. The total is an integer in 0..500, so:

* comparison is exact and fast,
* ties are detected reliably,
* the printed average is computed only once at the end: `total / 5.0`, with
  `%.2f`.

The project document explicitly requires comparison by total out of 500.

---

## 5. Why each thread/rank keeps a local Top 10 and merges after the loop

A global shared Top 10 would need a lock around every candidate insertion. With
10^7 students, contention would dominate.

The partition argument: the global Top 10 is a subset of the union of the local
Top 10 lists. If a student is in the global Top 10 but not in their partition's
Top 10, then ten students in that same partition are strictly better, and those
ten would also beat them globally - contradiction. Therefore keeping only 10
candidates per partition is sufficient.

Implementation: `stats_offer_top` inserts into a sorted array of 10; unused
slots have `roll = -1`; `stats_merge_aggregates` re-offers every valid entry.
Merge is deterministic because the order is total (total desc, roll asc).

---

## 6. Why the per-thread blocks are padded

`stats_t` is 208 bytes. Two adjacent thread blocks in a plain array would share
a 64-byte cache line (thread 0's tail and thread 1's head). If both threads
write their block, the cache line ping-pongs between cores - **false sharing**,
even though the variables are logically private.

The OpenMP files define:

```c
typedef struct {
    stats_t agg;
    unsigned char pad[64 - (sizeof(stats_t) % 64)];
} padded_stats_t;                       /* 256 bytes = 4 cache lines */
_Static_assert(sizeof(padded_stats_t) % 64 == 0, "...");
static padded_stats_t g_locals[MAX_THREADS] __attribute__((aligned(64)));
```

Stride 256 bytes → no two threads ever touch the same line. The static assert
prevents a future field addition from silently reintroducing sharing. In this
project the hot loop only writes the block when a new extreme or a Top-10
candidate appears, but the padding keeps even those writes independent.

The controlled microbenchmark in `experiments/false_sharing.c` (measured in
`results/false_sharing.csv` and Table 6 of `report/report.md`) demonstrates this
effect directly: at 8 threads, the packed variant is 4.51x slower than the
padded variant (0.853 s vs 0.189 s median).

---

## 7. Why `MPI_MAXLOC` / `MPI_MINLOC` on `MPI_2INT`

Each rank produces the pair `(mark, loc)` of its own extreme. MPI's predefined
reduction:

* `MPI_MAXLOC` returns the pair with the largest first value and, among equal
  first values, the **smallest second value**;
* `MPI_MINLOC` returns the smallest first value and, among ties, the smallest
  second value.

That is exactly the project tie rule. Sentinels:

* local max starts at `mark = -1, loc = INT_MAX`,
* local min starts at `mark = 101, loc = INT_MAX`.

A rank with zero rows contributes a pair that cannot win (except when every
rank is empty, which the reader rejects). No special case is needed for uneven
division, including ranks that receive zero rows when p > n.

A deterministic merge at rank 0 would also be possible (gather all candidates),
but MAXLOC/MINLOC is the idiomatic collective and is verified by the diff tests.

---

## 8. Why the hybrid uses `MPI_THREAD_FUNNELED`

`MPI_Init_thread(&argc, &argv, MPI_THREAD_FUNNELED, &provided)` requests the
weakest level that is still safe here:

* OpenMP threads never call MPI. All collectives happen after the parallel
  region is joined, on the master thread.
* MPI therefore does not need to serialize concurrent calls from several
  threads (`MPI_THREAD_MULTIPLE`), which is more expensive and harder to
  reason about.
* `MPI_THREAD_FUNNELED` guarantees the master-thread-only pattern.
* If the implementation returns a lower level, the code still only ever calls
  MPI from the master thread, so the pattern remains valid; a warning is
  printed to stderr.

The hybrid structure is "MPI across nodes, OpenMP within a node", which matches
the course's cluster model.

---

## 9. How timing is measured

| Phase | Sequential / OpenMP | MPI / hybrid |
|---|---|---|
| clock | `omp_get_wtime()` | `MPI_Wtime()` |
| read | before `dataset_load` → after parse | before `dataset_load` on rank 0 → after `Scatterv` **and** `MPI_Barrier` |
| analysis start | after read | after the same `MPI_Barrier` |
| analysis end | after local statistics | after local statistics **and** all collectives |
| analysis reported | local time | `MPI_Reduce(MPI_MAX)` of rank times (slowest rank) |

Why include the barrier in read time: it completes the distribution and aligns
all ranks; no rank can start analysis before the last block has arrived. Why
not include the final timing reduction in analysis: it must happen after each
rank reports its time; adding it would be self-referential. Its cost is one
tiny reduction of a double.

Every configuration is run 5 times and the median is used. The raw CSVs keep
all runs so the spread can be inspected.

---

## 10. How correctness is verified

1. `bin/seq` produces the baseline stdout.
2. Every parallel stdout is passed through `sed '/^Time(analysis):/d'`.
3. `diff` must be empty, byte for byte.
4. `scripts/check_correctness.sh` covers 36 configurations across three
   datasets and exits non-zero on any failure.
5. Independent oracle: a separate NumPy implementation of the statistics was
   run on `medium.csv` and `large.csv`; its nine lines matched the C output
   exactly (this catches "all four versions share the same bug" situations).

Note on integers: all reductions are integer additions. Integer addition is
associative, so the order of thread/rank contribution does not change the
result. This is why no floating-point epsilon is involved anywhere.

---

## 11. How speedup and efficiency are calculated

With `T1` = sequential median **analysis** time and `Tp` = parallel median
analysis time using p workers:

```
S(p) = T1 / Tp
E(p) = (S(p) / p) × 100%
```

For hybrid, `p = processes × threads`. Read time is excluded from S(p) by the
project definition; it is still reported and analysed because it caps the total
speedup:

```
total speedup = (T1_read + T1_analysis) / (Tp_read + Tp_analysis)
```

The report computes both and shows the read share (read / total) per version.

---

## 12. Resolution of formatting ambiguities

The project statement contains a typo in the Top-10 example
(`(<avg2})`) and leaves edge cases open. Choices, in priority order:

1. Explicit statistical/tie rules from the statement.
2. Deterministic output.
3. Required precision: overall average 4, subject averages 4, pass rates 2,
   Top-10 averages 2, timing 4 decimals.
4. Everything else is secondary.

Consequent decisions:

* Top-10 separator is `", "` → printed as `, roll ...`; each entry is
  `roll <n>(<avg>)`.
* `Passed/ Failed` keeps the space after the slash exactly as specified.
* If fewer than 10 valid students exist, print all of them (loop stops at
  `top_count`).
* Empty dataset: the reader refuses a file with no valid rows, so statistics
  are never printed for an empty input.
* Averages use the student count as denominator for subject averages and pass
  rates, and `students × 5` for the overall average.
* `%.2f%%` prints a literal percent sign after the value.

---

## 13. Reader design

* The entire file is read with one `fread` into a buffer. This makes "read
  time" meaningful and avoids millions of `fscanf` calls.
* Integers are parsed by a hand-written scanner; `memchr` finds each newline.
* The header is skipped if the first bytes are `roll_no` - a data file without
  a header also works.
* CRLF and LF both accepted (the generator writes CRLF on Windows).
* Malformed rows are skipped with a warning (max 10 warnings), and the total is
  reported; the parser never silently stores garbage.
* Capacity grows geometrically from `file_size / 16`; for the generated files
  growth rarely happens.
* `roll <= 0`, non-digits, wrong field count and marks outside 0..100 are
  malformed.

---

## 14. Environment adaptations (without changing the design)

* The core application is C11 and uses only GCC, OpenMP and MPI.
* On Windows the build uses MSYS2 UCRT64 GCC and Microsoft MPI. MS-MPI ships
  no `mpicc`, so `tools/mpicc` forwards GCC flags and appends `-lmsmpi`;
  `tools/mpirun` drops Open-MPI-only flags. On Linux/Colab the real `mpicc`
  and `mpirun` are found first and the wrappers are irrelevant.
* Scatter counts and displacements are `int` because a 10^7-row file fits
  easily; the sums and student counts are `long long` because the total marks
  do not fit in 32 bits.

---

## 15. Why no `critical`/`atomic` in the OpenMP analysis loop

A critical section serializes all threads on every iteration; with 10^7
iterations the program would be slower than sequential. An atomic increment has
the same cache-line contention problem at a smaller scale. The design instead:

* accumulates scalar sums/counts in per-thread reduction copies (register/local
  memory, no synchronization),
* keeps extremes and Top 10 in padded per-thread blocks (written rarely),
* merges once at the end - O(threads × 10) work.

This is the standard "private accumulation, single merge" pattern.

---

## 16. Known limitations (honest list)

* On Windows, `omp_get_wtime()` has ~1 ms resolution; `small` analysis times
  are quantized (2-4 ms) and speedups there are noisy. Medium/large are used
  for the quantitative discussion. Linux `clock_gettime` gives nanoseconds.
* MS-MPI has no `--oversubscribe` flag; it simply starts processes. The
  oversubscribed experiment is therefore only meaningful on Linux/Colab.
* Read time is serial by design; the total-time ceiling is analysed, not hidden.
* The absolute speedup on this laptop is limited by memory bandwidth: one pass
  over 90 MB of marks at ~10 GB/s already bounds the ideal time.
