# Contribution Statement

CS-401 Parallel and Distributed Computing - semester project
**Parallel and Distributed Student Result Analysis System**

---

**Sajidullah Khan - 4995-FOC/BSCS/F23-B**

I owned the distributed-memory side of the project. I designed and implemented
`src/mpi.c`, including the rank-0-reads-and-scatters architecture, the uneven
division of rows (`base/rem`, per-rank counts and displacements), the
`MPI_Scatterv` of the roll array as `MPI_INT` and the marks array as
`MPI_UNSIGNED_CHAR` with counts multiplied by five, the 14-slot
`MPI_Reduce(MPI_SUM)` for sums and pass counts, the `MPI_MAXLOC`/`MPI_MINLOC`
reduction on `MPI_2INT` pairs encoding `(mark, roll*10+subject)`, and the
`MPI_Gather` of each rank's local Top 10 with the deterministic merge at rank 0.
I also implemented `src/hybrid.c`: `MPI_Init_thread` with
`MPI_THREAD_FUNNELED`, OpenMP analysis inside each rank with padded per-thread
blocks, a merge to rank-local statistics, and all MPI calls kept on the master
thread after the parallel region. I built the timing methodology (barrier before
the analysis timer, slowest rank via `MPI_Reduce(MPI_MAX)`), verified the MPI and
hybrid versions for 1, 2, 3, 4, 5, 7 and 8 processes against the sequential
baseline, investigated the uneven-division and sentinel edge cases, and led the
performance analysis: speedup/efficiency, Amdahl serial-fraction estimation
from the measurements, communication-cost discussion, and the false-sharing and
memory-bandwidth analysis. I also reviewed the shared statistics engine for the
tie-breaking rules used by the MPI reductions.

---

**Hamza Tahir - 4962-FOC/BSCS/F23-B**

I owned the environment, input path, baseline and shared-memory version. I set
up the build environment (GCC, OpenMP, Open MPI on Linux/Colab and MSYS2 with
MS-MPI on Windows), compiled the provided dataset generator unmodified, and
generated and validated the small, medium and large datasets. I implemented and
reviewed the shared CSV reader in `src/common.c`: reading the file into one
buffer, skipping the header, parsing six integers per row with a hand-written
scanner, supporting LF and CRLF, growing the arrays geometrically, and skipping
malformed lines with warnings. I implemented `src/sequential.c` as the
correctness baseline and the OpenMP version `src/openmp.c`: the fork-join
parallel region, static work sharing, reductions for all sums and counts,
padded per-thread blocks for highest/lowest and Top 10, and the merge after the
loop. I wrote the correctness-check script, the benchmark script that records
five runs per configuration, the machine-information collector, and supported
the summary-table and graph generation. I also drafted large parts of the
README and the report's Introduction, Design and Correctness sections, and I can
explain the whole MPI/hybrid structure at a high level.

---

Both members read and reviewed every source file, ran the full correctness
suite together, and rehearsed the 10-minute demo. Individual viva performance
may adjust the marks, as stated in the project document.
