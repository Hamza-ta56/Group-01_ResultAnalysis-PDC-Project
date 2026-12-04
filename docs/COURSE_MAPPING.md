# Course Concept Mapping

How every lecture of CS-401 is demonstrated (or explicitly discussed) in this
project. "Evidence" means a file, a measurement, or a viva answer.

---

## Lecture 1-2 - Parallel vs distributed computing, clusters, challenges

**Concept.** Parallel computing solves one problem with multiple workers;
distributed computing spreads work over independent memories connected by a
network. Clusters/grids/clouds differ in ownership and coupling. Challenges:
decomposition, communication, synchronization, load balance, heterogeneity,
fault tolerance.

**In this project.**

* `bin/omp` is parallel computing inside one address space.
* `bin/mpi` is distributed computing: each rank has private memory and only
  messages move data (`MPI_Scatterv`).
* `bin/hybrid` is the cluster pattern: MPI between processes, OpenMP inside a
  process.
* Load balance: row counts differ by at most one (`base/rem`).
* Communication cost is measured: for MPI the read phase includes the scatter,
  and the analysis phase includes all collectives.
* Heterogeneity is not simulated; the report notes it as a limitation.

**Viva line:** "Same algorithm, same answer; what changes is where the data
lives and how partial results travel back."

---

## Lecture 3 - Flynn's taxonomy, SIMD/MIMD, ILP/DLP

**Concept.** SISD/SIMD/MISD/MIMD; instruction-level vs data-level parallelism;
vector units.

**In this project.**

* Sequential C is SISD at the source level (the compiler may auto-vectorize the
  simple mark loop, which is a real example of ILP/SIMD extraction).
* OpenMP threads and MPI ranks are MIMD: different workers execute the same
  code on different data (SPMD style).
* The data-parallel nature of the workload - five independent marks per
  student, independent rows - is why static row blocks work so well.
* No explicit SIMD intrinsics are used; the report discusses why the compiler
  can vectorize the sum loop and why the memory-bound nature limits gains.

---

## Lecture 4a - Shared vs distributed memory, UMA/NUMA, OpenMP/MPI/GPU

**Concept.** Shared memory (one address space, cache coherence) vs distributed
memory (private address spaces, explicit messages). UMA vs NUMA. Programming
models: OpenMP, MPI, CUDA, hybrid.

**In this project.**

* `openmp.c`: threads share `ds.marks`; no data copy; synchronization by
  reduction/merge.
* `mpi.c`: every rank owns only its slice (`my_marks`); the original array is
  freed conceptually after scatter (the code keeps it on rank 0 but never reads
  it during analysis).
* `hybrid.c`: both.
* NUMA is discussed in the report: on a multi-socket machine, memory placement
  would matter; this laptop is UMA, so the measurement cannot show NUMA effects.

---

## Lecture 4b - OpenMP fork-join, `parallel for`, reduction, races

**Concept.** Fork-join lifecycle, work sharing, data-sharing clauses, reduction,
race conditions, scheduling.

**In this project (`src/openmp.c`).**

| Concept | Code |
|---|---|
| fork-join | `#pragma omp parallel` … implicit join at the closing brace |
| work sharing | `#pragma omp for schedule(static)` |
| reduction | `reduction(+: g_students, g_total, g_s1 … g_passed, g_failed)` |
| race avoidance | per-thread `g_locals[tid]` with no sharing of writes |
| no `critical`/`atomic` in loop | sums use private reduction copies |
| merge after join | `stats_merge_aggregates` over `nthreads` blocks |

A race would occur if all threads incremented one global `passed` without a
reduction: the read-modify-write is not atomic and updates are lost. The
reduction gives each thread a private copy and combines at the end.

Why static scheduling: every row costs the same (~constant work), so static
blocks minimize overhead and give contiguous access.

**Demonstration in viva:** remove the `reduction` clause and use a plain shared
variable - the total becomes wrong. Or run with `OMP_NUM_THREADS=8` and compare.

---

## Lecture 5 - Interconnection networks

**Concept.** Static (mesh, torus, hypercube, tree) vs dynamic (bus, crossbar,
multistage such as Omega, complete graph, star); bisection bandwidth, latency,
diameter.

**In this project.**

* On a single laptop all ranks share one memory bus and the OS scheduler; MPI
  messages are memory copies, not a real network. The measured "communication
  cost" is therefore a lower bound.
* The report explains that a bus limits aggregate bandwidth (all cores compete
  for the same memory controller), which is visible as sublinear speedup and
  as MPI being close to OpenMP on one machine.
* The scatter/gather pattern is topology-agnostic; on a cluster the root would
  be a hotspot - a star-like communication pattern - and a tree-based
  `MPI_Scatter` implementation may be faster.
* No network simulator is used; the discussion is analytical.

---

## Lecture 6 - Message passing, rank/size/communicator, Send/Recv, collectives

**Concept.** `MPI_Comm_rank`, `MPI_Comm_size`, `MPI_COMM_WORLD`, point-to-point
`MPI_Send`/`MPI_Recv`, collective operations, blocking vs non-blocking.

**In this project.**

* Rank/size/communicator: `mpi.c` and `hybrid.c`, first lines after init.
* Point-to-point is not used directly; `MPI_Scatterv` is a collective built on
  point-to-point messages. The viva answer explains how a scatter could be
  hand-written as p sends/receives from rank 0, and why the collective is
  preferable.
* Collectives used: `MPI_Bcast` (row count), `MPI_Scatterv` (rolls, marks),
  `MPI_Reduce` (SUM, MAXLOC, MINLOC, MAX time), `MPI_Gather` (Top 10),
  `MPI_Barrier`.
* Blocking semantics: all calls return after the local buffer can be reused /
  the operation is complete; there is no overlap or non-blocking communication,
  which the report lists as future work.

---

## Lecture 7 - MPI in practice: Scatter/Reduce, Colab workflow

**Concept.** Practical distribution of arrays, uneven splits, `Scatterv`,
reductions, root-only output, running as root in containers.

**In this project.**

* Uneven division formula in `mpi.c`:
  `base = n/p`, `rem = n%p`, rank r gets `base + (r < rem)`,
  displacement `r*base + min(r, rem)`.
* Marks count/displacement multiply by 5 (five bytes per student).
* Root-only printing: `if (rank == 0) output_print(...)`.
* Root/Colab flags handled by `scripts/lib.sh` (`--allow-run-as-root`,
  `--oversubscribe`).
* `scripts/setup_colab.sh` reproduces the Colab installation.

---

## Lecture 8 - Memory hierarchy, caches, AMAT, locality, coherence, MESI, false sharing, consistency

**Concept.** Registers/L1/L2/L3/DRAM, cache lines, hit/miss, AMAT, temporal and
spatial locality, coherence protocols (MESI), false sharing, memory consistency
models.

**In this project.**

* **Locality:** compact 5-byte marks are contiguous; each thread gets a
  contiguous block; the sequential scan is stride-1. This is spatial locality.
* **Cache line:** 64 bytes. A thread block smaller than a line would share it.
* **False sharing:** prevented by padding `padded_stats_t` to 256 bytes and
  aligning the array to 64 bytes; `_Static_assert` enforces it.
* **Coherence:** in OpenMP, the shared arrays are read-only after loading, so no
  coherence traffic in the hot loop; only the per-thread blocks are written.
  MESI would otherwise invalidate lines when another core writes.
* **Memory bandwidth:** the analysis reads ~50 MB (marks) + ~40 MB (rolls) for
  `large`; at a few GB/s this takes tens of milliseconds, which is the
  measured floor and the reason efficiency falls below 100%.
* **AMAT:** not computed numerically because the cache configuration is not
  exposed by the OS; the report explains the formula and why the workload is
  bandwidth-bound rather than latency-bound (streaming, predictable).
* **Consistency:** all communication is through MPI collective operations,
  which provide the required synchronization; no lock-free shared-memory
  protocol is implemented on top of MPI.

**Evidence in results:** efficiency drops as p grows on `large`, while
`omp` with 2-4 threads is close to linear; the read share of total time is
large for every version. Both are consistent with a bandwidth/Amdahl
explanation, not with a synchronization bug.

---

## Mapping summary

| Lecture | Strongest evidence | File |
|---|---|---|
| 1-2 | four versions, distribution cost | `src/*.c`, `results/` |
| 3 | SPMD, data parallelism, auto-vectorization | `src/sequential.c` |
| 4a | two memory models side by side | `src/openmp.c`, `src/mpi.c` |
| 4b | fork-join, reduction, race avoidance | `src/openmp.c` |
| 5 | bus/bisection discussion | `report/report.md` §Discussion |
| 6 | rank/size/communicator, collectives | `src/mpi.c` |
| 7 | uneven Scatterv, Colab flags | `src/mpi.c`, `scripts/` |
| 8 | compact layout, padding, bandwidth | `src/stats.*`, `src/openmp.c` |
