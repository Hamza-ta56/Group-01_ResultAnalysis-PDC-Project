# GitHub Commit Plan - Hamza Tahir (4962)

**Project:** CS-401 Parallel and Distributed Student Result Analysis System
**Repository:** `Group-01_ResultAnalysis-PDC-Project` at https://github.com/Hamza-ta56/Group-01_ResultAnalysis-PDC-Project.git
**Owner of this plan:** Hamza Tahir - environment, reader, sequential, OpenMP, scripts, documentation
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

Only one member creates the repository; the other clones it. This member is the
repository owner and release manager.

```bash
cd "D:/BS Computer Science/Semester 7 Fall 26/Parallel and Distributed Computing/Semester Project/Group-01_ResultAnalysis"
git init
git branch -M main
git remote add origin https://github.com/Hamza-ta56/Group-01_ResultAnalysis-PDC-Project.git

git config user.name  "Hamza Tahir"
git config user.email "<your GitHub email>"
```

Before the first commit, confirm `.gitignore` excludes datasets, binaries and
run outputs:

```bash
git check-ignore -v data/small.csv bin/seq.exe results/run_outputs/x.txt
git add .gitignore README.md Makefile src/gen_students.c
git commit -m "chore: initialize repository and add provided generator"
git push -u origin main
```

Branch workflow for this member:

```bash
git switch main
git pull --rebase origin main
git switch -c feat/csv-reader
# edit, build, test
git add src/common.h src/common.c
git commit -m "feat(reader): add buffered CSV parser"
git push -u origin feat/csv-reader
# open a pull request; Sajidullah reviews; use "Rebase and merge", never "Squash"
```

Use rebase-and-merge or a normal merge so the individual dated commits remain
visible. Squash-merging destroys the per-file history this plan is building.

---

## 2. What this member owns

| Area | Files | Role |
|---|---|---|
| Build and hygiene | `.gitignore`, `Makefile`, `src/gen_students.c` | primary author (generator must stay unmodified) |
| Shared input/core | `src/common.h`, `src/common.c`, `src/stats.h`, `src/stats.c`, `src/output.h`, `src/output.c` | primary author |
| Sequential baseline | `src/sequential.c` | primary author |
| OpenMP version | `src/openmp.c` | primary author |
| Automation | all files in `scripts/` | primary author |
| General documentation | `README.md`, `docs/PROJECT_OVERVIEW.md`, `docs/COURSE_MAPPING.md`, `docs/MILESTONES.md`, `docs/RUBRIC_CHECKLIST.md`, `docs/INTEGRITY_AND_AI_USE.md`, `docs/VIVA_PREP.md`, `docs/GUIDE_Hamza_4962.md` | primary author |
| Report production | `report/report.css`, `report/report.pdf`, Introduction/Design/Correctness sections of `report/report.md` | primary author |
| Benchmark environment | `results/machine_info.txt`, `results/correctness/*` | primary author |
| Shared review | `src/mpi.c`, `src/hybrid.c`, `experiments/false_sharing.c` | reviewer |

Sajidullah owns MPI, hybrid, the Windows MPI shims, the false-sharing
experiment, the architecture diagram and the final performance artifacts.
Review his pull requests; do not duplicate his commits.

---

## 3. Commit ledger

Dates are the days the work is to be done, not dates to backdate. "Gate" is the
minimum check before committing.

| # | Date | Day | Files | Work | Commit message | Gate |
|---:|---|---|---|---|---|---|
| 1 | 2026-11-14 | Sat | `.gitignore`, `README.md` (stub), `Makefile` (skeleton), `src/gen_students.c`, `docs/GITHUB_PLAN_Hamza_4962.md` | Initialise the repository. Add the provided generator **verbatim**. Add build skeleton and this plan. | `chore: initialize repository and add provided generator` | `git check-ignore` confirms exclusions |
| 2 | 2026-11-15 | Sun | `src/common.h`, `src/common.c` | Add dataset types and the buffered CSV reader: header skip, LF/CRLF, manual integer scanner, geometric growth, malformed-row warnings. | `feat(reader): add buffered CSV parser` | parses small/medium/large counts |
| 3 | 2026-11-16 | Mon | `src/stats.h`, `src/stats.c` | Add the statistics engine: 14 `long long` accumulators, integer sums, single division, extremes with `roll*10+subject`, deterministic Top-10. | `feat(stats): add shared statistics engine` | unit-style check on 3 hand rows |
| 4 | 2026-11-17 | Tue | `src/output.h`, `src/output.c`, `src/sequential.c`, `Makefile` | Add the canonical printer and TIMING line; implement the sequential baseline; add the `seq` target. | `feat(seq): add canonical output and baseline` | output matches the required format |
| 5 | 2026-11-18 | Wed | `src/openmp.c`, `Makefile` | Add the first OpenMP version: parallel for with static schedule, 14-variable reduction, per-thread stats placeholders, merge. | `feat(omp): add parallel analysis with reductions` | `OMP_NUM_THREADS=1..4` matches seq |
| 6 | 2026-11-19 | Thu | `src/openmp.c` | Add 64-byte aligned padded per-thread blocks, per-thread high/low and Top-10, deterministic merge. Add `_Static_assert` for padding. | `feat(omp): remove false sharing with padded blocks` | `OMP_NUM_THREADS=1..8` diffs clean |
| 7 | 2026-11-20 | Fri | `scripts/lib.sh`, `scripts/check_correctness.sh`, `results/correctness/.gitkeep`, first seq/omp logs | Add shared script helpers, exact-diff correctness check, and commit the first small-dataset logs. | `test: add exact-diff correctness harness` | script exits nonzero on a deliberate mismatch |
| 8 | 2026-11-21 | Sat | `scripts/setup_colab.sh`, `Makefile` (dataset targets), `README.md` | Add Linux/Colab setup, dataset targets, and build/run instructions. Generate all three datasets locally (never commit them). | `build: add dataset generation and Colab setup` | `make datasets` produces 100k/1M/10M |
| 9 | 2026-11-22 | Sun | `scripts/run_benchmarks.sh`, `scripts/machine_info.sh`, `results/machine_info.txt` | Add the five-run benchmark driver and machine-info collector. Record the actual machine specification. | `feat(scripts): add benchmark driver and machine info` | one smoke configuration writes a TIMING row |
| 10 | 2026-11-23 | Mon | `scripts/summarize_results.py`, `scripts/make_plots.py`, first small-dataset graphs | Add median/speedup/efficiency summarisation and the four required plots. Commit initial small-dataset outputs. | `feat(scripts): add summary tables and four plots` | medians match a manual calculation |
| 11 | 2026-11-24 | Tue | `README.md` | Document repository layout, prerequisites, build, run, test, benchmark and packaging commands. | `docs: document repository layout and commands` | commands work from a clean clone |
| 12 | 2026-11-25 | Wed | `docs/PROJECT_OVERVIEW.md`, `docs/COURSE_MAPPING.md` | Write the system overview and lecture-by-lecture concept mapping. | `docs: add project overview and course mapping` | every major concept points to code |
| 13 | 2026-11-26 | Thu | `docs/MILESTONES.md`, `docs/RUBRIC_CHECKLIST.md` | Add the milestone timeline and rubric-to-evidence checklist. | `docs: add milestones and rubric checklist` | every rubric row has evidence |
| 14 | 2026-11-27 | Fri | `docs/VIVA_PREP.md`, `docs/INTEGRITY_AND_AI_USE.md` | Add the shared viva question bank (sequential/OpenMP first) and the honest AI-use disclosure. | `docs: add viva preparation and AI disclosure` | answers agree with code |
| 15 | 2026-11-28 | Sat | `docs/GUIDE_Hamza_4962.md` | Write the 20-section beginner guide for the reader, sequential version, OpenMP, scripts and whole-system explanation. | `docs: add sequential and OpenMP beginner guide` | 20 sections present |
| 16 | 2026-11-29 | Sun | `report/report.md` | Draft Abstract, Introduction, Design (reader, layout, stats, sequential, OpenMP, MPI, hybrid) and Correctness sections. | `docs(report): draft introduction, design and correctness` | every algorithm described matches code |
| 17 | 2026-11-30 | Mon | `report/report.css` | Add the A4 print stylesheet: margins, typography, table styling, figure widths, page-break rules. | `docs(report): add print stylesheet` | browser print preview is readable |
| 18 | 2026-12-01 | Tue | `scripts/make_report_pdf.sh`, `report/report.pdf` | Add PandoctoHTMLtoheadless-Edge PDF build; produce the first complete PDF. | `build(report): add PDF pipeline` | PDF opens; page count recorded |
| 19 | 2026-12-02 | Wed | `scripts/package.sh`, `Makefile` | Add ZIP packaging with dataset/binary exclusions and the `report`, `package`, `clean` targets. | `build: add report and submission packaging targets` | ZIP listing contains no dataset CSV |
| 20 | 2026-12-03 | Thu | all `results/correctness/*.{out,err}`, `docs/RUBRIC_CHECKLIST.md` | Run the full 36-configuration matrix on small, medium and large; commit the logs and mark rubric evidence. | `test: verify all 36 configurations on three datasets` | `36 passed, 0 failed`; no `.diff` |
| 21 | 2026-12-04 | Fri | `CONTRIBUTION_STATEMENT.md` | Add one accurate paragraph per member; state who owned which files and what was reviewed. | `docs: add contribution statement` | both members agree on wording |
| 22 | 2026-12-05 | Sat | `docs/VIVA_PREP.md` | Extend the question bank to the whole project: speedup, efficiency, Amdahl, read vs analysis, packaging. | `docs: expand whole-project viva answers` | formulas checked against tables |
| 23 | 2026-12-06 | Sun | `src/common.c`, `src/openmp.c` | Final code review: comments only where the reason is non-obvious; check overflow, CRLF, padding, merge determinism. No cosmetic churn. | `refactor: final review of reader and OpenMP code` | 36/36 still passes |
| 24 | 2026-12-07 | Mon | `.gitignore`, `scripts/package.sh`, `README.md` | Packaging dry run from a clean clone; fix any accidental tracked artifact or exclusion. | `chore: verify clean-clone build and package` | clean clone builds; ZIP checks pass |
| 25 | 2026-12-08 | Tue | `report/report.md`, `report/report.pdf` | Correct any report/table mismatch, rebuild the PDF, confirm exactly 12 pages. | `docs(report): rebuild final 12-page PDF` | page count 12; numbers match CSV |
| 26 | 2026-12-09 | Wed | `docs/RUBRIC_CHECKLIST.md`, `README.md` | Final documentation pass: rubric status, reproduction commands, limitations, demo script. | `docs: finalize rubric status and reproduction steps` | checklist has no placeholders |
| 27 | 2026-12-10 | Thu | all final artifacts, tag `v1.0-submission` | Final acceptance run, package the ZIP, tag the release, confirm the tag points at the tested commit. | `chore: finalize submission v1.0` | `36 passed, 0 failed`; ZIP verified |

**Total:** 27 dated commits by this member between 14 November and 10 December.
No commits on days without real work.

---

## 4. Daily commands and acceptance checks

### 14 November - first commit

```bash
git switch -c chore/repo-init
git add .gitignore README.md Makefile src/gen_students.c \
        docs/GITHUB_PLAN_Hamza_4962.md
git commit -m "chore: initialize repository and add provided generator"
git push -u origin chore/repo-init
```

Check that the generator is byte-identical to the provided file before
committing. Never "clean it up", reformat it, or change its seed.

### 15 November - reader

`src/common.c` must:

- read the whole file in one `fread` into a heap buffer;
- skip the header only when present;
- accept LF and CRLF;
- parse exactly one roll plus five marks per row;
- reject marks outside 0-100 and non-positive rolls;
- warn once per malformed row, up to ten detailed warnings;
- grow arrays geometrically, not one row at a time;
- store 9 bytes per student (`int` roll + 5 `unsigned char` marks).

Gate:

```bash
make gen
./bin/gen_students 100000 /tmp/t.csv
./bin/seq /tmp/t.csv   # after the sequential commit
```

### 16 November - statistics

Check the tie rule on hand-written rows:

```
roll 2: 90 90 90 90 90
roll 1: 90 90 90 90 90
```

`highest` must report roll 1, because the location is
`roll*10 + subject` and subject numbering starts at 1. All sums are
`long long`; division happens once in `stats_finalize`.

### 17 November - sequential baseline

The canonical stdout has exactly these lines in this order:

```
Students: ...
Overall average: ...
Highest mark: ...
Lowest mark: ...
Passed/ Failed: ...
Subject averages: ...
Subject pass rate: ...
Top 10: ...
Time(analysis): ... s
```

The TIMING line goes to stderr as
`TIMING read=... analysis=... total=...`. Keep four decimals on averages and
two on pass rates and Top-10 averages.

### 18-19 November - OpenMP

Rules to verify before each commit:

- `#pragma omp parallel for schedule(static)` distributes rows.
- 14 reduction variables, one per `long long` or count.
- No `critical`, `atomic`, locks or mutexes inside the analysis loop.
- Per-thread `stats_t` blocks are 64-byte aligned and padded to 256 bytes.
- Each thread keeps its own high/low and Top-10; merge is deterministic.
- Output is byte-identical for 1, 2, 4 and 8 threads.

```bash
for t in 1 2 4 8; do
  OMP_NUM_THREADS=$t ./bin/omp data/small.csv > /tmp/o$t.txt
  diff <(./bin/seq data/small.csv | sed '/^Time(analysis):/d') \
       <(sed '/^Time(analysis):/d' /tmp/o$t.txt)
done
```

### 20 November - correctness harness

`scripts/check_correctness.sh` must:

- use only `bin/seq` as the baseline;
- delete only the `Time(analysis):` line, never the TIMING stderr line;
- write logs under `results/correctness/`;
- write a `.diff` file on failure;
- exit nonzero if any configuration fails.

Test the failure path deliberately with a corrupted copy, then restore it.

### 21-23 November - datasets, benchmarks, summaries

```bash
make datasets
DATASETS="small" RUNS=1 bash scripts/run_benchmarks.sh
python scripts/summarize_results.py
python scripts/make_plots.py
```

The benchmark script must run every required configuration:

- sequential: 1 run configuration, repeated `RUNS` times;
- OpenMP: threads 1, 2, 4, 8;
- MPI: processes 1, 2, 4, 8;
- hybrid: 1×8, 2×4, 4×2, 8×1.

Every row stores read, analysis and total time. The summariser uses the median
of five runs, computes speedup from analysis time only, and efficiency as
`speedup / workers × 100` (workers = processes × threads for hybrid).

### 24-28 November - documentation

Documentation commits do not need a build gate, but every code path mentioned
must exist and every command must have been run. Cross-check formulas against
`src/stats.c` and `scripts/summarize_results.py` before committing.

### 29 November - 1 December - report

The report must fit 8-12 pages. Target 12 pages exactly:

- A4, 14 mm top, 13 mm sides, 15 mm bottom;
- body 9.3 pt, line-height 1.36;
- tables 7.9 pt;
- figures at 56% width, wide figures at 98%;
- no forced page break before Discussion.

Build:

```bash
make report
python -c "import pypdf; print(len(pypdf.PdfReader('report/report.pdf').pages))"
```

The page count must print 12.

### 2 December - packaging

`scripts/package.sh` must exclude:

```
data/*.csv      bin/*           *.o        *.obj       *.exe
results/run_outputs/*           report/report.html      tmp_*
```

It must include source, scripts, docs, both guides, `report/report.pdf`,
`results/raw_timings.csv`, `results/summary.csv`, tables, graphs, correctness
logs and the false-sharing experiment. Use `grep` without `-q` inside the
script so `pipefail` does not turn a successful check into a SIGPIPE failure.

### 3 December - full correctness

```bash
DATASETS="small medium large" bash scripts/check_correctness.sh
find results/correctness -name '*.diff' -print
```

The final command must print nothing. The summary line must be
`36 passed, 0 failed`.

### 10 December - release

```bash
make clean
make all
make correctness
GROUP=Group-01 make package
unzip -t ../Group-01_ResultAnalysis.zip
git tag -a v1.0-submission -m "CS-401 submission: 36/36 correctness, 12-page report"
git push origin main --tags
```

Sajidullah performs an independent ZIP check after the tag. Do not move the tag
afterwards; if a fix is needed, create `v1.0.1`.

---

## 5. Review duties on Sajidullah's pull requests

| Date | Sajidullah's pull request | What you check |
|---|---|---|
| 15 Nov | `feat(mpi): add MPI skeleton and platform shims` | all ranks reach finalize; only rank 0 prints |
| 17-18 Nov | `feat(mpi): uneven partitions` / `Scatterv` | counts/displacements and ×5 marks arithmetic |
| 19-20 Nov | `feat(mpi): reductions and top-10` | `MPI_2INT` tie semantics, `MPI_MAX` timing |
| 21-23 Nov | `feat(hybrid): FUNNELED and OpenMP analysis` | no MPI inside parallel regions |
| 24 Nov | `experiment: false-sharing microbenchmark` | counters increment every iteration |
| 26 Nov | `docs(report): architecture diagram` | legible at print size; matches code |
| 29 Nov | `bench: large-dataset results` | row count and medians match raw data |
| 30 Nov - 2 Dec | report Results/Discussion | every number traces to `summary.csv` |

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
date it first appears in this member's plan; files first created by Sajidullah
are marked "S".

| File / pattern | First commit | Primary author | This member's action |
|---|---|---|---|
| `.gitignore` | 14 Nov | Hamza | author; final review 7 Dec |
| `README.md` | 14 Nov | Hamza | author; performance section added by Sajidullah 5 Dec |
| `CONTRIBUTION_STATEMENT.md` | 4 Dec | Hamza | author; both members confirm |
| `Makefile` | 14 Nov | Hamza | author base; MPI/hybrid targets added by Sajidullah 23 Nov |
| `src/gen_students.c` | 14 Nov | provided | commit unmodified; never edit |
| `src/common.h`, `src/common.c` | 15 Nov | Hamza | author |
| `src/stats.h`, `src/stats.c` | 16 Nov | Hamza | author; Sajidullah reviews |
| `src/output.h`, `src/output.c` | 17 Nov | Hamza | author |
| `src/sequential.c` | 17 Nov | Hamza | author |
| `src/openmp.c` | 18-19 Nov | Hamza | author |
| `src/mpi.c` | 15 Nov (S) | Sajidullah | review |
| `src/hybrid.c` | 21 Nov (S) | Sajidullah | review |
| `tools/mpicc`, `tools/mpirun` | 15 Nov (S) | Sajidullah | review |
| `experiments/false_sharing.c` | 24 Nov (S) | Sajidullah | review |
| `scripts/setup_colab.sh` | 21 Nov | Hamza | author |
| `scripts/lib.sh` | 20 Nov | Hamza | author |
| `scripts/check_correctness.sh` | 20 Nov | Hamza | author |
| `scripts/run_benchmarks.sh` | 22 Nov | Hamza | author |
| `scripts/summarize_results.py` | 23 Nov | Hamza | author |
| `scripts/make_plots.py` | 23 Nov | Hamza | author |
| `scripts/machine_info.sh` | 22 Nov | Hamza | author |
| `scripts/make_report_pdf.sh` | 1 Dec | Hamza | author |
| `scripts/package.sh` | 2 Dec | Hamza | author |
| `docs/PROJECT_OVERVIEW.md` | 25 Nov | Hamza | author |
| `docs/COURSE_MAPPING.md` | 25 Nov | Hamza | author |
| `docs/MILESTONES.md` | 26 Nov | Hamza | author |
| `docs/RUBRIC_CHECKLIST.md` | 26 Nov | Hamza | author; final status 9 Dec |
| `docs/INTEGRITY_AND_AI_USE.md` | 27 Nov | Hamza | author |
| `docs/DESIGN_DECISIONS.md` | 14 Nov (S) | shared | review; Sajidullah authors MPI sections |
| `docs/VIVA_PREP.md` | 27 Nov | Hamza | author; Sajidullah adds MPI answers 4 Dec |
| `docs/GUIDE_Hamza_4962.md` | 28 Nov | Hamza | author |
| `docs/GUIDE_Sajidullah_4995.md` | 28 Nov (S) | Sajidullah | review |
| `docs/GITHUB_PLAN_Hamza_4962.md` | 14 Nov | Hamza | author |
| `docs/GITHUB_PLAN_Sajidullah_4995.md` | 14 Nov (S) | Sajidullah | read |
| `report/report.md` | 29 Nov | shared | author Intro/Design/Correctness; Sajidullah adds Results/Discussion |
| `report/report.css` | 30 Nov | Hamza | author |
| `report/diagrams/mpi_hybrid_distribution.svg` | 26 Nov (S) | Sajidullah | review |
| `report/report.pdf` | 1 Dec | Hamza builds | author final build; 12 pages |
| `results/correctness/.gitkeep` | 20 Nov | Hamza | author |
| `results/correctness/{dataset}_seq.{out,err}` | 20 Nov | Hamza | author |
| `results/correctness/{dataset}_omp_t*.{out,err}` | 20 Nov | Hamza | author |
| `results/correctness/{dataset}_mpi_p*.{out,err}` | 24 Nov (S) | shared | review |
| `results/correctness/{dataset}_hybrid_*.{out,err}` | 25 Nov (S) | shared | review |
| `results/raw_timings.csv` | 27 Nov (S) | Sajidullah | review row count |
| `results/summary.csv` | 29 Nov (S) | Sajidullah | verify formulas |
| `results/tables/small_table.md` | 29 Nov (S) | Sajidullah | review |
| `results/tables/medium_table.md` | 29 Nov (S) | Sajidullah | review |
| `results/tables/large_table.md` | 29 Nov (S) | Sajidullah | review |
| `results/tables/all_tables.md` | 29 Nov (S) | Sajidullah | review |
| `results/graphs/speedup_large.png` | 23 Nov / 29 Nov | shared | initial small-dataset output; final review |
| `results/graphs/efficiency_large.png` | 23 Nov / 29 Nov | shared | initial small-dataset output; final review |
| `results/graphs/analysis_time_vs_dataset.png` | 23 Nov / 29 Nov | shared | initial output; final review |
| `results/graphs/read_vs_analysis_stacked.png` | 23 Nov / 29 Nov | shared | initial output; final review |
| `results/machine_info.txt` | 22 Nov | Hamza | author |
| `results/false_sharing.csv` | 1 Dec (S) | Sajidullah | review |
| `data/*.csv` | never | - | ignored by Git |
| `bin/*` | never | - | ignored by Git |
| `results/run_outputs/*` | never | - | ignored by Git |
| `report/report.html` | never | - | ignored by Git |

---

## 7. End-of-window checklist

- [ ] Every commit in the ledger exists with the intended date and message.
- [ ] `git log --author="Hamza" --date=short --pretty=format:"%ad %s"` shows
      work spread across 14 Nov - 10 Dec, with no backdated commits.
- [ ] `make all` is warning-free.
- [ ] `make correctness` prints `36 passed, 0 failed`.
- [ ] `git status` is clean; no dataset or binary is tracked.
- [ ] A fresh clone builds and packages without missing files.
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
