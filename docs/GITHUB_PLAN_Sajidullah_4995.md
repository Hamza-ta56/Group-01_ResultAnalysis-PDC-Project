# GitHub Commit Plan - Sajidullah Khan (4995)

**Project:** CS-401 Parallel and Distributed Student Result Analysis System
**Repository:** `Group-01_ResultAnalysis-PDC-Project` at https://github.com/Hamza-ta56/Group-01_ResultAnalysis-PDC-Project.git
**Owner of this plan:** Sajidullah Khan - MPI, hybrid, performance analysis
**Planning window:** Saturday 14 November 2026 to Thursday 10 December 2026
**Submission deadline:** Friday 18 December 2026

---

## 0. Read this first - integrity rules

This is a **forward-looking work and commit plan**, not a way to rewrite the
past. The repository was assembled as a prototype before this plan. Do **not**
pretend that work happened on dates when it did not.

Use the plan in one of two honest ways:

1. **Recommended if the prototype is already complete.** Publish the current
   tree now as one clearly labelled baseline commit
   (`chore: import working prototype baseline`). Then use the dates below for
   real review, re-testing, refactoring, documentation and measured benchmark
   runs. The instructor sees a short early history followed by a month of
   genuine work.
2. **Only if you actually rebuild.** Re-derive each component from the project
   statement and your own design on the scheduled day, run the tests shown, and
   commit only what you wrote and verified that day. Do not re-add finished
   files just to populate dates.

Non-negotiable rules for every commit:

- Never use `git commit --date`, `GIT_AUTHOR_DATE`, `GIT_COMMITTER_DATE`, or a
  rewritten author identity.
- Commit only on the day you did the work.
- Every code commit must compile with `make all` and pass the stated test.
- Do not commit generated results from runs you did not perform.
- Do not commit `data/*.csv`, `bin/`, `*.exe`, `*.o`, `report/report.html`, or
  `results/run_outputs/`.
- Be able to explain every commit in viva. If you cannot explain it, do not
  commit it.
- Keep the AI disclosure in `docs/INTEGRITY_AND_AI_USE.md` accurate.

If these rules conflict with a request to make the history "look older", the
rules win. A shorter truthful history is worth more than a long false one.

---

## 1. Repository setup (do once, on 14 November)

Only one member creates the repository; the other clones it.

```bash
# Member creating the repository
cd "D:/BS Computer Science/Semester 7 Fall 26/Parallel and Distributed Computing/Semester Project/Group-01_ResultAnalysis"
git init
git branch -M main
git remote add origin https://github.com/Hamza-ta56/Group-01_ResultAnalysis-PDC-Project.git

# Both members, on every machine
git config user.name  "Sajidullah Khan"
git config user.email "<your GitHub email>"
git clone https://github.com/Hamza-ta56/Group-01_ResultAnalysis-PDC-Project.git
```

Publish `.gitignore` before anything else. Confirm that Git ignores datasets
and binaries:

```bash
git check-ignore -v data/small.csv bin/seq.exe results/run_outputs/x.txt
```

Branch workflow for this member:

```bash
git switch main
git pull --rebase origin main
git switch -c feat/mpi-scatterv
# edit, build, test
git add src/mpi.c
git commit -m "feat(mpi): scatter rolls and marks with uneven counts"
git push -u origin feat/mpi-scatterv
# open a pull request; Hamza reviews; use "Rebase and merge", never "Squash"
```

Use rebase-and-merge or a normal merge so the individual dated commits remain
visible. Squash-merging destroys the per-file history this plan is building.

---

## 2. What this member owns

| Area | Files | Role |
|---|---|---|
| Distributed version | `src/mpi.c` | primary author |
| Hybrid version | `src/hybrid.c` | primary author |
| Windows MPI shims | `tools/mpicc`, `tools/mpirun` | primary author |
| False-sharing study | `experiments/false_sharing.c`, `results/false_sharing.csv` | primary author |
| Performance artifacts | `results/raw_timings.csv`, `results/summary.csv`, `results/tables/*.md`, `results/graphs/*.png` | runs and commits final measurements |
| Architecture diagram | `report/diagrams/mpi_hybrid_distribution.svg` | primary author |
| Report analysis | performance, Amdahl, communication, false sharing, hybrid discussion inside `report/report.md` | section author |
| MPI/hybrid documentation | `docs/GUIDE_Sajidullah_4995.md`, MPI answers in `docs/VIVA_PREP.md`, MPI/hybrid sections of `docs/DESIGN_DECISIONS.md` | primary author |
| Build contributions | `mpi`, `hybrid`, `false-sharing` targets in `Makefile` | co-author |
| Shared review | `src/stats.c`, `src/openmp.c`, correctness logs | reviewer |

Hamza owns the reader, statistics engine, sequential and OpenMP versions,
scripts, general documentation and packaging. Review his pull requests; do not
duplicate his commits.

---

## 3. Commit ledger

Dates are the days the work is to be done, not dates to backdate. "Gate" is the
minimum check before committing.

| # | Date | Day | Files | Work | Commit message | Gate |
|---:|---|---|---|---|---|---|
| 1 | 2026-11-14 | Sat | `docs/DESIGN_DECISIONS.md`, `docs/GITHUB_PLAN_Sajidullah_4995.md` | Write MPI/hybrid design notes: rank-0 read, uneven split formulas, reduction plan, FUNNELED choice. Commit this plan. | `docs: outline MPI and hybrid design` | Markdown review |
| 2 | 2026-11-15 | Sun | `src/mpi.c`, `tools/mpicc`, `tools/mpirun` | Add MPI skeleton: argument parsing, `MPI_Init`, rank/size, rank-0-only printing, finalize. Add Windows compiler/launcher shims. | `feat(mpi): add MPI skeleton and platform shims` | `mpicc` builds skeleton |
| 3 | 2026-11-17 | Tue | `src/mpi.c` | Implement `base = n/p`, `rem = n%p`, per-rank counts and displacements; rank 0 loads data and broadcasts `n`. | `feat(mpi): compute uneven partitions and broadcast size` | p=1 and p=3 smoke runs |
| 4 | 2026-11-18 | Wed | `src/mpi.c` | Add `MPI_Scatterv` for rolls (`MPI_INT`) and marks (`MPI_UNSIGNED_CHAR`, counts ×5, displacements ×5). | `feat(mpi): scatter rolls and marks with uneven counts` | output matches serial structure |
| 5 | 2026-11-19 | Thu | `src/mpi.c` | Add local accumulation and `MPI_Reduce(MPI_SUM)` for the 14 `long long` totals; `MAXLOC`/`MINLOC` on `MPI_2INT` for highest/lowest. | `feat(mpi): reduce sums, pass counts and extrema` | p=1..4 small dataset diff |
| 6 | 2026-11-20 | Fri | `src/mpi.c` | Add per-rank Top-10, `MPI_Gather`, deterministic rank-0 merge; add `MPI_Barrier` before analysis timer and slowest-rank `MPI_MAX`. | `feat(mpi): gather top-10 and add rank-safe timing` | full p=1..8 diff on small |
| 7 | 2026-11-21 | Sat | `src/hybrid.c` | Add `MPI_Init_thread(MPI_THREAD_FUNNELED)`, argument handling, rank-0 read and scatter skeleton; keep all MPI calls on the master thread. | `feat(hybrid): initialize FUNNELED MPI and distribute rows` | builds and runs p=1 |
| 8 | 2026-11-22 | Sun | `src/hybrid.c` | Add per-rank OpenMP analysis with padded per-thread blocks, rank-local merge, and shared statistics finalisation. | `feat(hybrid): add per-rank OpenMP analysis` | `OMP_NUM_THREADS=4`, p=2 diff |
| 9 | 2026-11-23 | Mon | `src/hybrid.c`, `Makefile` | Add global reductions, gathered Top-10 merge, and slowest-rank timing. Add `mpi` and `hybrid` Makefile targets with the shared core. | `feat(hybrid): add global reduction and timing` | `make hybrid`; p×t combos run |
| 10 | 2026-11-24 | Tue | `results/correctness/small_mpi_p*.{out,err}`, `experiments/false_sharing.c`, `Makefile` | Run MPI 1/2/4/8 on small, commit logs. Add padded-vs-packed counter microbenchmark and `false-sharing` target. | `test(mpi): verify four process counts on small` | all four diffs empty |
| 11 | 2026-11-25 | Wed | `results/correctness/small_hybrid_*.{out,err}`, `docs/DESIGN_DECISIONS.md` | Run all four hybrid combinations on small; add worked uneven-partition example to the design notes. | `test(hybrid): verify 1x8, 2x4, 4x2, 8x1` | four diffs empty |
| 12 | 2026-11-26 | Thu | `report/diagrams/mpi_hybrid_distribution.svg` | Draw the three-band architecture diagram: distribute, compute per rank, combine. Keep text legible when printed at 56% width. | `docs(report): add MPI/hybrid architecture diagram` | renders in a browser |
| 13 | 2026-11-27 | Fri | `results/raw_timings.csv` (small + medium rows) | Run five repetitions for every configuration on small and medium; append raw rows. Do not invent missing runs. | `bench: record five runs on small and medium` | 130 rows for two datasets |
| 14 | 2026-11-28 | Sat | `docs/GUIDE_Sajidullah_4995.md` | Write the 20-section MPI/hybrid/performance guide, including "how to explain your partner's part". | `docs: add MPI and hybrid beginner guide` | 20 sections present |
| 15 | 2026-11-29 | Sun | `results/raw_timings.csv` (large rows), `results/summary.csv`, `results/tables/*.md`, `results/graphs/*.png` | Run five repetitions on large, compute medians, commit summary, three dataset tables and final graphs. | `bench: add large-dataset runs and summary tables` | 195 total data rows; four PNGs |
| 16 | 2026-11-30 | Mon | `report/report.md` | Write the Results section (three tables, four figures, observations) and the first half of the Discussion (fastest configuration per dataset, Amdahl). | `docs(report): add measured results and Amdahl analysis` | numbers match `summary.csv` |
| 17 | 2026-12-01 | Tue | `results/false_sharing.csv`, `report/report.md` | Run the 100M-iteration microbenchmark, commit the CSV, add the false-sharing subsection with measured medians. | `experiment: add false-sharing measurements` | 1/2/4/8 thread rows present |
| 18 | 2026-12-02 | Wed | `report/report.md` | Add communication-cost analysis and the hybrid comparison caveat (different code path, not extra parallelism). | `docs(report): discuss communication and hybrid results` | every claim has a number |
| 19 | 2026-12-03 | Thu | `results/correctness/{small,medium,large}_mpi_*`, `results/correctness/{small,medium,large}_hybrid_*` | Re-run MPI and hybrid after all code changes on all three datasets. Hamza commits the full 36-log matrix on the same day; commit here only if your MPI/hybrid logs differ, otherwise report the clean result in the pull request. Also run p=3/5/7 once and record it in the guide. | `test: re-verify MPI and hybrid on all datasets` | no `.diff` files |
| 20 | 2026-12-04 | Fri | `docs/VIVA_PREP.md` | Add and refine 20 MPI/hybrid questions with short answers and whiteboard derivations. | `docs: expand MPI and hybrid viva answers` | answers cross-checked with code |
| 21 | 2026-12-05 | Sat | `README.md` | Add the measured large-dataset table, speedup caveats, and the false-sharing evidence bullet. | `docs: add measured performance summary to README` | table matches report |
| 22 | 2026-12-06 | Sun | `src/mpi.c`, `src/hybrid.c` | Final code review: comments only where the reason is non-obvious, check `long long`, sentinels, tie pairs, and FUNNELED discipline. No cosmetic churn. | `refactor: final review of MPI and hybrid code` | 36/36 correctness still passes |
| 23 | 2026-12-07 | Mon | `docs/DESIGN_DECISIONS.md` | Finalise the decision record: why Scatterv, why `MPI_2INT`, why padding, why FUNNELED, known limitations. | `docs: finalize design decision record` | every decision has a reason |
| 24 | 2026-12-08 | Tue | `report/report.pdf`, `docs/RUBRIC_CHECKLIST.md` | Verify the rebuilt PDF is 12 pages, numbers match the CSV, and check the MPI/hybrid rubric rows. Commit only if the PDF actually changed. | `docs(report): rebuild final PDF` | 12 pages; visual check |
| 25 | 2026-12-09 | Wed | `docs/GUIDE_Sajidullah_4995.md`, `docs/VIVA_PREP.md` | Rehearse the 10-minute demo; fix anything you could not explain; update the guide with the questions you missed. | `docs: revise guide after demo rehearsal` | demo runs end to end |
| 26 | 2026-12-10 | Thu | `CONTRIBUTION_STATEMENT.md` | Confirm your contribution paragraph is accurate, run the full acceptance suite independently, and verify Hamza's `v1.0-submission` tag and ZIP. Do not create a second tag. | `docs: confirm contribution statement` | `36 passed, 0 failed`; tag points at tested commit |

**Total:** 26 dated commits by this member between 14 November and 10 December.
No commits on days without real work.

---

## 4. Daily commands and acceptance checks

### 14 November - design notes and plan

```bash
git switch -c docs/mpi-design
# edit docs/DESIGN_DECISIONS.md and add this plan
git add docs/DESIGN_DECISIONS.md docs/GITHUB_PLAN_Sajidullah_4995.md
git commit -m "docs: outline MPI and hybrid design"
git push -u origin docs/mpi-design
```

The design note must contain the uneven-split formulas:

```
base = n / p
rem  = n % p
rows(r)       = base + (r < rem ? 1 : 0)
row_displ(r)  = r * base + min(r, rem)
marks_count(r) = rows(r) * 5
marks_displ(r) = row_displ(r) * 5
```

### 15 November - MPI skeleton and shims

Create `src/mpi.c` with `MPI_Init`, `MPI_Comm_rank`, `MPI_Comm_size`,
argument validation, and `MPI_Finalize`. Every rank must reach finalisation,
including error paths. Gate:

```bash
make mpi
./bin/mpi data/small.csv        # rank 0 prints, others stay silent
mpiexec -n 2 ./bin/mpi data/small.csv
```

### 17-20 November - distribution and collectives

Commit in the order shown in the ledger. After each commit:

```bash
make all
bash scripts/check_correctness.sh
```

Only the configurations implemented so far need to pass; record which ones you
ran in the commit body. Do not claim untested configurations.

Checklist for `src/mpi.c` before commit 6:

- `MPI_Scatterv` counts are `int`, not `long long`.
- Marks counts and displacements are multiplied by 5.
- Empty ranks (rows = 0) receive valid pointers or `MPI_IN_PLACE`-safe buffers.
- Highest/lowest use `(mark, roll*10+subject)` and `MPI_MAXLOC`/`MPI_MINLOC`.
- Top-10 merge compares integer totals first, then smaller roll.
- `MPI_Barrier` is immediately before the analysis start timestamp.
- Analysis duration is reduced with `MPI_MAX`, not `MPI_SUM`.
- Only rank 0 calls `output_print` and `output_print_timing`.

### 21-23 November - hybrid

`MPI_Init_thread` must request exactly `MPI_THREAD_FUNNELED` and verify the
provided level. No MPI call may occur inside an OpenMP region. The master
thread performs all collectives after the parallel region ends. Gate:

```bash
make hybrid
for combo in "1 8" "2 4" "4 2" "8 1"; do
  p=${combo% *}; t=${combo#* }
  OMP_NUM_THREADS=$t mpiexec -n $p ./bin/hybrid data/small.csv > /tmp/h.out
done
diff <(./bin/seq data/small.csv | sed '/^Time(analysis):/d') \
     <(sed '/^Time(analysis):/d' /tmp/h.out)
```

### 24 November - false-sharing experiment

`experiments/false_sharing.c` must increment a `volatile` counter on every
iteration. Two variants:

- packed: adjacent `long long` counters, so several share one cache line;
- padded: each counter aligned to 64 bytes and padded to a full line.

Run `make false-sharing` and keep the generated CSV. Do not commit run outputs
from a different machine and present them as this machine's measurements.

### 27-29 November - benchmarks

```bash
DATASETS="small medium" RUNS=5 bash scripts/run_benchmarks.sh
DATASETS="large" RUNS=5 bash scripts/run_benchmarks.sh
python scripts/summarize_results.py
python scripts/make_plots.py
```

Before committing, verify the raw CSV row count:

```bash
# header + 3 datasets x 13 configurations x 5 runs = 196 lines
wc -l results/raw_timings.csv
```

If a run is missing, rerun it. Never fill a gap with an estimated number.

### 3 December - final correctness sweep

```bash
DATASETS="small medium large" bash scripts/check_correctness.sh
find results/correctness -name '*.diff' -print
```

The last command must print nothing. Commit the `.out` and `.err` logs that the
script wrote. If any `.diff` exists, fix the code and amend the day's work
before committing.

### 10 December - independent release verification

Hamza is the release manager and creates the tag. Do not create a second tag.

```bash
git fetch --tags
git log --oneline --decorate -5
make clean
make all
make correctness
GROUP=Group-01 make package
unzip -l ../Group-01_ResultAnalysis.zip | grep -E "data/.*csv|/bin/|run_outputs"
git show --stat v1.0-submission
```

The `grep` must print nothing. The tag must point at the commit that passed the
acceptance suite. The ZIP must contain source, scripts, docs, report PDF,
results and both guides.

If a fix is required after the tag, ask Hamza to create `v1.0.1`; never move or
force-update a published tag.

---

## 5. Review duties on Hamza's pull requests

You are the required reviewer for these files even though you do not author
them. Review on the date shown, leave comments, and approve only after running
the gate.

| Date | Hamza's pull request | What you check |
|---|---|---|
| 15 Nov | `feat(common): implement buffered CSV parser` | LF/CRLF handling, malformed rows, compact storage |
| 16 Nov | `feat(stats): finalize averages and top-10` | integer sums, one division, tie rules |
| 18-19 Nov | `feat(omp): reduction and padded per-thread stats` | no `critical`/`atomic`, padding size, merge correctness |
| 20 Nov | `test: add correctness script` | only `Time(analysis):` stripped, nonzero exit on failure |
| 22-23 Nov | `feat(scripts): benchmark and summary` | five runs, median, speedup/efficiency formulas |
| 29 Nov | `docs(report): draft introduction and design` | no claims that contradict measured data |
| 2 Dec | `build: add report and package targets` | datasets and binaries excluded |
| 3 Dec | `test: verify all 36 configurations` | your MPI/hybrid logs are present and clean |

Approval comment template:

```
Reviewed and reproduced on <date>.
Commands: make all; DATASETS=... bash scripts/check_correctness.sh
Result: <n> passed, 0 failed.
Checked: <specific risk>.
```

---

## 6. Complete file coverage

Every file that belongs in the repository is listed here. "First commit" is the
date it first appears in this member's plan; files first created by Hamza are
marked "H". Generated logs are grouped by pattern.

| File / pattern | First commit | Primary author | This member's action |
|---|---|---|---|
| `.gitignore` | 14 Nov (H) | Hamza | review only |
| `README.md` | 14 Nov (H) | Hamza | add performance section 5 Dec |
| `CONTRIBUTION_STATEMENT.md` | 30 Nov (H) | Hamza | confirm own paragraph 10 Dec |
| `Makefile` | 14 Nov (H) | Hamza | add `mpi`, `hybrid`, `false-sharing` targets 23-24 Nov |
| `src/gen_students.c` | 14 Nov (H) | provided | never modify |
| `src/common.h`, `src/common.c` | 15 Nov (H) | Hamza | review; consume API |
| `src/stats.h`, `src/stats.c` | 16 Nov (H) | Hamza | review integer/tie semantics |
| `src/output.h`, `src/output.c` | 17 Nov (H) | Hamza | review canonical format |
| `src/sequential.c` | 17 Nov (H) | Hamza | use as correctness baseline |
| `src/openmp.c` | 18-19 Nov (H) | Hamza | review padding and merge |
| `src/mpi.c` | 15 Nov | Sajidullah | author |
| `src/hybrid.c` | 21 Nov | Sajidullah | author |
| `tools/mpicc`, `tools/mpirun` | 15 Nov | Sajidullah | author |
| `experiments/false_sharing.c` | 24 Nov | Sajidullah | author |
| `scripts/setup_colab.sh` | 21 Nov (H) | Hamza | review |
| `scripts/lib.sh` | 20 Nov (H) | Hamza | review |
| `scripts/check_correctness.sh` | 20 Nov (H) | Hamza | run for MPI/hybrid |
| `scripts/run_benchmarks.sh` | 22 Nov (H) | Hamza | run all datasets |
| `scripts/summarize_results.py` | 23 Nov (H) | Hamza | verify formulas |
| `scripts/make_plots.py` | 23 Nov (H) | Hamza | verify four graphs |
| `scripts/machine_info.sh` | 22 Nov (H) | Hamza | review |
| `scripts/make_report_pdf.sh` | 1 Dec (H) | Hamza | review |
| `scripts/package.sh` | 2 Dec (H) | Hamza | verify exclusions |
| `docs/PROJECT_OVERVIEW.md` | 25 Nov (H) | Hamza | review |
| `docs/COURSE_MAPPING.md` | 25 Nov (H) | Hamza | review |
| `docs/MILESTONES.md` | 26 Nov (H) | Hamza | review dates |
| `docs/RUBRIC_CHECKLIST.md` | 26 Nov (H) | Hamza | check MPI/hybrid rows 8 Dec |
| `docs/INTEGRITY_AND_AI_USE.md` | 27 Nov (H) | Hamza | confirm disclosure accuracy |
| `docs/DESIGN_DECISIONS.md` | 14 Nov | shared | author MPI/hybrid sections |
| `docs/VIVA_PREP.md` | 27 Nov (H) | Hamza | add MPI/hybrid answers 4 Dec |
| `docs/GUIDE_Hamza_4962.md` | 28 Nov (H) | Hamza | read; answer cross-questions |
| `docs/GUIDE_Sajidullah_4995.md` | 28 Nov | Sajidullah | author |
| `docs/GITHUB_PLAN_Hamza_4962.md` | 14 Nov (H) | Hamza | read |
| `docs/GITHUB_PLAN_Sajidullah_4995.md` | 14 Nov | Sajidullah | author |
| `report/report.md` | 29 Nov (H) | shared | author Results/Discussion sections |
| `report/report.css` | 30 Nov (H) | Hamza | review print layout |
| `report/diagrams/mpi_hybrid_distribution.svg` | 26 Nov | Sajidullah | author |
| `report/report.pdf` | 1 Dec (H) | Hamza builds | verify 12 pages |
| `results/correctness/.gitkeep` | 20 Nov (H) | Hamza | none |
| `results/correctness/{dataset}_seq.{out,err}` | 20 Nov (H) | Hamza | use as baseline |
| `results/correctness/{dataset}_omp_t*.{out,err}` | 20 Nov (H) | Hamza | review |
| `results/correctness/{dataset}_mpi_p*.{out,err}` | 24 Nov | shared | author/commit |
| `results/correctness/{dataset}_hybrid_*.{out,err}` | 25 Nov | shared | author/commit |
| `results/raw_timings.csv` | 27 Nov | Sajidullah | author (append-only runs) |
| `results/summary.csv` | 29 Nov | Sajidullah | commit generated medians |
| `results/tables/small_table.md` | 29 Nov | Sajidullah | commit |
| `results/tables/medium_table.md` | 29 Nov | Sajidullah | commit |
| `results/tables/large_table.md` | 29 Nov | Sajidullah | commit |
| `results/tables/all_tables.md` | 29 Nov | Sajidullah | commit |
| `results/graphs/speedup_large.png` | 29 Nov | Sajidullah | commit |
| `results/graphs/efficiency_large.png` | 29 Nov | Sajidullah | commit |
| `results/graphs/analysis_time_vs_dataset.png` | 29 Nov | Sajidullah | commit |
| `results/graphs/read_vs_analysis_stacked.png` | 29 Nov | Sajidullah | commit |
| `results/machine_info.txt` | 22 Nov (H) | Hamza | review hardware claims |
| `results/false_sharing.csv` | 1 Dec | Sajidullah | author |
| `data/*.csv` | never | - | ignored by Git |
| `bin/*` | never | - | ignored by Git |
| `results/run_outputs/*` | never | - | ignored by Git |
| `report/report.html` | never | - | ignored by Git |

---

## 7. End-of-window checklist

- [ ] Every commit in the ledger exists with the intended date and message.
- [ ] `git log --author="Sajidullah" --date=short --pretty=format:"%ad %s"` shows
      work spread across 14 Nov - 10 Dec, with no backdated commits.
- [ ] `make all` is warning-free.
- [ ] `make correctness` prints `36 passed, 0 failed`.
- [ ] `git status` is clean; no dataset or binary is tracked.
- [ ] The ZIP is named `Group-01_ResultAnalysis.zip` and excludes datasets.
- [ ] The report PDF is 12 pages and its numbers match `results/summary.csv`.
- [ ] You can explain every file you committed without notes.
- [ ] `CONTRIBUTION_STATEMENT.md` describes what actually happened.
- [ ] AI assistance is disclosed honestly.

---

## 8. What not to do

- Do not run `git commit --date="..."` or edit `GIT_AUTHOR_DATE`.
- Do not push the entire finished tree on 14 November and then make empty
  commits to fill the calendar.
- Do not commit other members' work under your name.
- Do not commit `.csv` datasets, binaries, run-output spam, or generated HTML.
- Do not rewrite `main` history after the partner has pulled it.
- Do not claim a benchmark was run on a date or machine when it was not.
- Do not let the commit history tell a story you cannot defend in viva.
