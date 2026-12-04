# Milestones

Suggested schedule, with the exact evidence to show at each checkpoint.
A missed milestone costs 5 marks from the final total, so the checklists are
designed to be verifiable in under ten minutes.

Deadline: **18-12-2026**. The dates below leave a one-week buffer.

---

## M1 - Sequential + OpenMP working, outputs match
**Target: 15-11-2026**

- [x] Repository scaffold, `.gitignore`, Makefile skeleton.
- [x] `src/gen_students.c` is the provided generator, unmodified.
- [x] `bin/gen_students` builds; `data/small.csv` has the correct header
      (`roll_no,S1,S2,S3,S4,S5`) and rows `1,...` upward.
- [x] Shared CSV reader (`src/common.c`) skips header, parses 6 integers,
      grows arrays, handles CRLF/LF and malformed lines.
- [x] Shared stats (`src/stats.c`) implements all eight statistics and the
      deterministic tie rules.
- [x] `bin/seq` compiles with `-std=c11 -O2 -Wall -Wextra -Wpedantic -fopenmp`.
- [x] `bin/omp` uses `omp parallel`, `omp for`, reductions, padded per-thread
      blocks, and a merge after the loop.
- [x] OpenMP 1, 2, 4, 8 threads produce exactly the sequential stdout.
- [x] `make test` runs both without warnings.

**Evidence to show:** `make all`, `./bin/seq data/small.csv`,
`OMP_NUM_THREADS=4 ./bin/omp data/small.csv`, and a diff of the two outputs
with the timing line removed.

---

## M2 - MPI working, outputs match
**Target: 22-11-2026**

- [x] Rank 0 reads, computes uneven counts/displacements, `Scatterv` rolls and
      marks.
- [x] Local analysis per rank.
- [x] `MPI_Reduce(MPI_SUM)` for 14 sums/counts.
- [x] `MPI_MAXLOC` / `MPI_MINLOC` on `MPI_2INT`.
- [x] `MPI_Gather` of each rank's Top 10; rank 0 merges and prints.
- [x] `MPI_Barrier` before the analysis timer; slowest rank reported via
      `MPI_Reduce(MPI_MAX)`.
- [x] Only rank 0 prints.
- [x] 1, 2, 4, 8 processes match the baseline; 3, 5, 7 (uneven) also tested.
- [x] `mpirun --oversubscribe` / `--allow-run-as-root` handled by scripts.

**Evidence:** `DATASETS=small bash scripts/check_correctness.sh`, plus one
manual `mpirun -n 3` run.

---

## M3 - Hybrid working, benchmarks and graphs started
**Target: 29-11-2026**

- [x] `MPI_Init_thread(..., MPI_THREAD_FUNNELED, &provided)`.
- [x] Odd `provided` levels warned, pattern still master-thread-only.
- [x] MPI distribution identical to the MPI version.
- [x] OpenMP inside each rank; per-thread blocks merged to rank-local stats.
- [x] Collectives only after the parallel region.
- [x] 1×8, 2×4, 4×2, 8×1 match the baseline.
- [x] `scripts/run_benchmarks.sh` runs 5 repetitions and appends raw rows.
- [x] `scripts/summarize_results.py` produces medians + speedup/efficiency.
- [x] First graphs drawn.

**Evidence:** `make correctness`, then
`DATASETS="small medium" RUNS=5 bash scripts/run_benchmarks.sh`, then
`python3 scripts/summarize_results.py && python3 scripts/make_plots.py`.

---

## Final - report, ZIP, demo-ready
**Target: 15-12-2026 (submit 18-12-2026)**

- [x] Full benchmark on small, medium, large (5 runs each configuration).
- [x] `results/raw_timings.csv` keeps every run.
- [x] Tables for all three datasets in `results/tables/`.
- [x] Four required PNGs in `results/graphs/`.
- [x] `report/report.md` with the six required sections, diagram, tables,
      graphs and all five discussion questions answered with measured numbers.
- [x] `report/report.pdf` generated (or the command documented if the lab
      machine lacks LaTeX).
- [x] `docs/VIVA_PREP.md` and both personal guides complete.
- [x] Contribution statement with one paragraph per member.
- [x] `make package` produces `Group-01_ResultAnalysis.zip` without datasets.
- [x] Both members rehearse the 10-minute demo.

**Evidence:** `make package`, `unzip -l ../Group-01_ResultAnalysis.zip`,
and a timed dry run of the demo.

---

## Verification commands (run in this order)

```bash
make clean && make all
make datasets-small datasets-medium datasets-large
make correctness
make bench
make summarize
make plots
make machine-info
make report
make package
```

Expected: exit code 0 everywhere; correctness prints
`RESULT: 36 passed, 0 failed` for three datasets; the ZIP sanity check says
`OK: no dataset CSV in archive`.

---

## If a milestone is at risk

1. Do not skip correctness - a wrong fast program scores zero for that version.
2. Ship the previous milestone's working version, then add the new one behind a
   separate binary so the repository is always demo-able.
3. Benchmarks can be re-run quickly (`DATASETS=small medium` for a short cycle);
   results are reproducible because the seed is fixed.
4. Ask for help with the exact failing command and the diff output, not with a
   vague description.
