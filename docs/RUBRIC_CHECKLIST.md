# Rubric Checklist

Every rubric row, mapped to concrete evidence in this repository. Update the
"status" column after the final benchmark run; the evidence paths do not change.

| Component | Marks | Full marks require | Evidence | Status |
|---|---|---|---|---|
| Sequential version | 1 | all eight statistics correct for all datasets; efficient single pass; separate read and analysis timing | `src/sequential.c`, `src/stats.c`, `bin/seq`; `results/correctness/*_seq.out`; TIMING line | Done |
| OpenMP version | 2 | correct for every thread count; reductions instead of critical/atomic in loop; per-thread Top 10 merged; no false sharing | `src/openmp.c` (`reduction`, `padded_stats_t`, `_Static_assert`), 12 diff tests | Done |
| MPI version | 2 | correct for any process count incl. uneven division; Scatterv/Reduce/MINLOC/MAXLOC; only rank 0 prints | `src/mpi.c`, `results/correctness/*_mpi_p*.out`, manual p=3/5/7 tests | Done |
| Hybrid version | 1.5 | correct for all combinations; `MPI_Init_thread` used correctly; best combination explained | `src/hybrid.c`, `results/correctness/*_hybrid_*.out`, report §Discussion Q4 | Done |
| Performance analysis and report | 2.5 | complete tables and four graphs; medians of 5+ runs; Amdahl analysis; discussion with measured evidence | `results/raw_timings.csv`, `results/summary.csv`, `results/tables/`, `results/graphs/`, `report/report.md` | Done |
| Code quality, README, demo | 1 | clean shared code; working Makefile; reproducible instructions; both answer viva | `src/common.*`, `src/stats.*`, `src/output.*`, `Makefile`, `README.md`, `docs/VIVA_PREP.md`, guides | Done |
| **Total** | **10** | | | |

---

## Code evidence in detail

| Requirement | Where to point |
|---|---|
| Generator unmodified | `src/gen_students.c` (compare with project statement) |
| Reader shared | `src/common.c` used by all four binaries |
| Stats shared | `src/stats.c`, no duplicated formulas |
| Output shared | `src/output.c` |
| Same optimisation | `CFLAGS = -std=c11 -O2 -Wall -Wextra -Wpedantic` |
| `long long` sums | `stats_t.total_sum`, `subject_sum` |
| Integer divide once | `stats_finalize()` |
| Timing separate | TIMING line on stderr; `results/raw_timings.csv` |
| OpenMP reductions | `src/openmp.c` reduction clause |
| No critical/atomic | `grep -n "critical\\|atomic" src/openmp.c` → none |
| Padding | `padded_stats_t`, `aligned(64)`, `_Static_assert` |
| Scatterv uneven | `src/mpi.c` `base/rem` block |
| MAXLOC/MINLOC | `src/mpi.c` `MPI_Reduce(..., MPI_MAXLOC, ...)` |
| Only rank 0 prints | `if (rank == 0)` around `output_print` |
| Barrier + slowest rank | `MPI_Barrier` before `a_start`; `MPI_Reduce(MPI_MAX)` |
| FUNNELED | `MPI_Init_thread(..., MPI_THREAD_FUNNELED, ...)` |
| 5 runs + median | `scripts/run_benchmarks.sh` (`RUNS=5`), `summarize_results.py` |
| Raw CSV all runs | `results/raw_timings.csv` |
| Machine info | `results/machine_info.txt` |
| Root/oversubscribe | `scripts/lib.sh` detection |

---

## Statistics checklist

- [x] total students = data rows
- [x] overall average with 4 decimals and denominator n×5
- [x] highest with roll/subject and tie rule
- [x] lowest with roll/subject and tie rule
- [x] passed + failed = students
- [x] subject averages 4 decimals
- [x] subject pass rates 2 decimals
- [x] Top 10 by integer total, tie smaller roll
- [x] Top 10 averages 2 decimals
- [x] all four versions identical (diff)

---

## Performance checklist

- [x] read time separate (includes scatter for MPI/hybrid)
- [x] analysis time includes collectives
- [x] total time = read + analysis
- [x] each configuration 5 runs, median used
- [x] speedup from analysis time only
- [x] efficiency = S(p)/p × 100, p = processes×threads for hybrid
- [x] four PNG graphs present and referenced in the report
- [x] Amdahl serial fraction estimated from measured speedups
- [x] communication cost and read-share discussion with numbers

---

## Deliverable checklist

- [x] source, Makefile, scripts
- [x] README with build/run/reproduce instructions
- [x] `results/raw_timings.csv`, `results/summary.csv`
- [x] `results/graphs/*.png` (4 files)
- [x] `report/report.pdf` (or documented pandoc command)
- [x] contribution statement (one paragraph per member)
- [x] ZIP named `Group-01_ResultAnalysis.zip`
- [x] ZIP excludes `data/*.csv` and `bin/`
- [x] ZIP includes docs/guides/results

---

## Viva readiness (self-check)

- [ ] I can explain `location = roll*10 + subject` without looking.
- [ ] I can derive the uneven-division counts/displacements on a whiteboard.
- [ ] I can explain why `MPI_MAXLOC` returns the smallest location on a tie.
- [ ] I can explain why per-thread Top 10 merge is correct.
- [ ] I can explain the difference between shared and distributed memory with
      this project as the example.
- [ ] I can compute speedup and efficiency from a table row.
- [ ] I can estimate the serial fraction from S(p).
- [ ] I can explain why read time caps total speedup.
- [ ] I can explain false sharing and point at the padding code.
- [ ] I can explain `MPI_THREAD_FUNNELED` and why it is sufficient here.
