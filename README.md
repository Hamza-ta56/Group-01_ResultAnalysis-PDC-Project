# Group-01_ResultAnalysis

Parallel and Distributed Student Result Analysis System

**Course:** CS-401 Parallel and Distributed Computing (10% semester project)
**Instructor:** Dr. Tariq Sadad
**Program:** BS Computer Science, 7th Semester, International Islamic University Islamabad
**Deadline:** 18-12-2026

| Member | Roll number | Main responsibility |
|---|---|---|
| Sajidullah Khan | 4995-FOC/BSCS/F23-B | MPI, hybrid MPI+OpenMP, performance analysis |
| Hamza Tahir | 4962-FOC/BSCS/F23-B | Environment, reader, sequential, OpenMP, scripts, report drafting |

The project name is `Group-01_ResultAnalysis`. Use `GROUP=Group-01` for all
packaging commands. See `docs/MILESTONES.md` for the final checklist.

---

## 1. What this project does

One C11 application reads a CSV of student marks and computes eight statistics:

1. total students
2. overall average (4 decimals)
3. highest mark with roll number and subject
4. lowest mark with roll number and subject
5. passed / failed counts
6. subject-wise averages (4 decimals)
7. subject-wise pass rate (2 decimals)
8. Top 10 students by integer total (ties: smaller roll first)

It exists in **four versions that must produce identical statistics**:

| Binary | Memory model | Parallel technology |
|---|---|---|
| `bin/seq` | shared | none, correctness baseline |
| `bin/omp` | shared | OpenMP (`fork-join`, `reduction`) |
| `bin/mpi` | distributed | MPI (`Scatterv`, `Reduce`, `MAXLOC/MINLOC`, `Gather`) |
| `bin/hybrid` | distributed + shared | MPI between processes, OpenMP inside each process |

Read time and analysis time are measured separately. Speedup and efficiency are
computed from the **analysis** time (never from total time), exactly as the
project document requires.

---

## 2. Repository layout

```
Group-01_ResultAnalysis/
├── README.md                  this file
├── Makefile                   every build / test / benchmark target
├── .gitignore                 ignores datasets, binaries, temp files
├── CONTRIBUTION_STATEMENT.md  one paragraph per member
├── src/
│   ├── common.h / common.c    shared CSV reader (one buffer + manual parser)
│   ├── stats.h  / stats.c     shared statistics engine (all versions)
│   ├── output.h / output.c    shared canonical printer
│   ├── sequential.c           baseline
│   ├── openmp.c               OpenMP version
│   ├── mpi.c                  MPI version
│   ├── hybrid.c               MPI + OpenMP version
│   └── gen_students.c         dataset generator (provided starter code)
├── scripts/
│   ├── setup_colab.sh         apt install Open MPI etc.
│   ├── machine_info.sh        writes results/machine_info.txt
│   ├── check_correctness.sh   diff every configuration vs bin/seq
│   ├── run_benchmarks.sh      5 runs per configuration -> raw_timings.csv
│   ├── summarize_results.py   medians, speedup, efficiency, Markdown tables
│   ├── make_plots.py          the four required PNG graphs
│   ├── make_report_pdf.sh     report.md -> report.pdf
│   └── lib.sh, package.sh     shared helpers, ZIP creation
├── docs/                      overview, mapping, decisions, viva, guides
├── experiments/               false_sharing.c microbenchmark
├── tools/                     Windows MS-MPI compiler/launcher shims
├── report/                    report.md, report.pdf, report.css, diagrams/
├── results/                   raw timings, summary, tables, graphs, logs
├── data/                      generated CSVs (never submitted)
└── bin/                       compiled binaries (never submitted)
```

---

## 3. Quick start (Linux lab machine or Colab)

```bash
sudo apt-get update
sudo apt-get install -y build-essential openmpi-bin libopenmpi-dev python3-matplotlib

make all                 # builds bin/seq bin/omp bin/mpi bin/hybrid
make datasets-small      # 100,000 students,   ~2 MB
make datasets-medium     # 1,000,000 students, ~20 MB
make datasets-large      # 10,000,000 students, ~220 MB

./bin/seq data/small.csv
OMP_NUM_THREADS=4 ./bin/omp data/small.csv
mpirun --oversubscribe -n 4 ./bin/mpi data/small.csv
OMP_NUM_THREADS=4 mpirun --oversubscribe -n 2 ./bin/hybrid data/small.csv
```

On Colab (`root` user) add `--allow-run-as-root`; the project scripts detect
root and Open MPI automatically. `scripts/setup_colab.sh` installs everything.

### Windows (MSYS2 + Microsoft MPI)

The code is portable C11. If you build on Windows, use the MSYS2 **UCRT64**
toolchain and Microsoft MPI (MS-MPI):

```bash
# in an MSYS2 UCRT64 shell
pacman -S --needed mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-libgomp \
               mingw-w64-ucrt-x86_64-msmpi make zip unzip diffutils
winget install Microsoft.msmpi Microsoft.msmpisdk   # in PowerShell, once
export PATH=/ucrt64/bin:$PATH
make all
./tools/mpirun -n 4 ./bin/mpi data/small.csv        # wrapper around mpiexec.exe
```

MS-MPI has no `mpicc`, so the Makefile falls back to `tools/mpicc` (GCC +
`-lmsmpi`) and `tools/mpirun` (mpiexec that ignores Open-MPI-only flags). On
Linux these wrappers are never used: the real `mpicc` and `mpirun` are found.

---

## 4. Make targets

| Target | Purpose |
|---|---|
| `make all` | build the four binaries |
| `make gen` | build `bin/gen_students` |
| `make datasets-small/medium/large/datasets` | generate data |
| `make test` | quick smoke run on `small.csv` |
| `make correctness` | full `diff` against the sequential baseline |
| `make bench` | 5 runs × every configuration × selected datasets |
| `make summarize` | medians, speedup, efficiency, Markdown tables |
| `make plots` | the four PNG graphs |
| `make report` | `report.md` to `report.pdf` |
| `make machine-info` | write `results/machine_info.txt` |
| `make false-sharing` | run the padded-vs-packed counter microbenchmark |
| `make package` | create `Group-01_ResultAnalysis.zip` |
| `make clean` | remove binaries and temporary outputs |

Useful variables: `GROUP=Group-01`, `CC`, `MPICC`, `MPIRUN`, and for scripts
`DATASETS="small medium"` and `RUNS=5`.

---

## 5. Datasets

Generated by the **unmodified** provided generator (`src/gen_students.c`,
fixed seed 2026, xorshift64, ~1% absent students marked 0):

```bash
./bin/gen_students 100000    data/small.csv
./bin/gen_students 1000000   data/medium.csv
./bin/gen_students 10000000  data/large.csv
```

Format: `roll_no,S1,S2,S3,S4,S5`; rolls start at 1; marks are 0 to 100.
Datasets are **excluded from git and from the submission ZIP** (they are
regenerated in seconds with the commands above).

---

## 6. Output format (canonical)

Every version prints exactly these nine lines; only the timing line may vary:

```
Students: 1000000
Overall average: 59.3941
Highest mark: 100(roll 39011, S1)
Lowest mark: 0(roll 24, S2)
Passed/ Failed: 310636/ 689364
Subject averages: S1 59.3879 S2 59.4176 S3 59.4016 S4 59.3932 S5 59.3702
Subject pass rate: S1 79.19% S2 79.17% S3 79.14% S4 79.16% S5 79.10%
Top 10: roll 771682(86.20), roll 747569(84.80), ... (ten entries)
Time(analysis): 0.0380 s
```

A machine-readable sidecar line is written to **stderr** for the scripts:

```
TIMING read=0.088000 analysis=0.038000 total=0.126000
```

Correctness compares stdout after deleting only the `Time(analysis):` line.

### Deterministic tie rules

`location = roll_no * 10 + subject_number`.

* Highest: larger mark; ties use smaller location.
* Lowest: smaller mark; ties use smaller location.
* Top 10: integer total out of 500; ties use smaller roll; average printed with
  2 decimals.

The same rule is implemented by the shared `stats.c`, so all versions agree
bit-for-bit, including `MPI_MAXLOC` / `MPI_MINLOC`, which return the smallest
second value (location) on ties.

---

## 7. Correctness verification

```bash
make all
DATASETS="small medium large" bash scripts/check_correctness.sh
```

The script runs the sequential baseline, then:

* OpenMP with 1, 2, 4, 8 threads,
* MPI with 1, 2, 4, 8 processes (including uneven division, e.g. 3 or 7),
* hybrid 1×8, 2×4, 4×2, 8×1,

strips the timing line, and `diff`s the stdout. Logs are stored in
`results/correctness/`. It exits non-zero on any mismatch. The statistics were
also independently cross-checked against a small NumPy reference
implementation during development (see `docs/DESIGN_DECISIONS.md`).

---

## 8. Benchmarks, tables and graphs

```bash
make all
make bench        # 5 runs per configuration, all three datasets
make summarize    # results/summary.csv + results/tables/*.md
make plots        # results/graphs/*.png
```

* Raw data: `results/raw_timings.csv` contains **every** run, not only medians.
* Medians / speedup / efficiency: `results/summary.csv`.
* Report tables: `results/tables/{small,medium,large}_table.md`.
* Graphs: `results/graphs/speedup_large.png`, `efficiency_large.png`,
  `analysis_time_vs_dataset.png`, `read_vs_analysis_stacked.png`.
* False-sharing evidence: `make false-sharing` writes
  `results/false_sharing.csv` for the report's cache discussion.

`T1` is the sequential median analysis time on the same dataset. For the hybrid
version the number of workers is `p = processes × threads`. Efficiency is
`S(p) / p × 100%`.

### 8.1 Measured on the machine in §9

Large dataset, medians of five runs (full data in `results/summary.csv`):

| Version | Workers | Read (s) | Analysis (s) | Speedup | Efficiency |
|---|---:|---:|---:|---:|---:|
| Sequential | 1 | 0.8730 | 0.3650 | 1.00 | 100% |
| OpenMP | 4 | 0.8570 | 0.1040 | 3.51 | 87.7% |
| OpenMP | 8 | 0.8760 | 0.0800 | 4.56 | 57.0% |
| MPI | 8 | 0.9181 | 0.0787 | 4.64 | 57.9% |
| Hybrid | 2×4 | 0.8976 | 0.0672 | 5.43 | 67.9% |
| Hybrid | 8×1 | 0.8905 | 0.0627 | 5.82 | 72.7% |

Two honest caveats, both discussed in the report: the machine has 4 physical
cores (8 logical), so scaling flattens after four workers; and end-to-end
speedup is only 1.29× because the 238 MB read is serial and takes 0.87 to 0.92 s.
The small dataset takes 1 to 4 ms of analysis, which is at the 1 ms Windows timer
resolution, so its speedups are quantised and are not used as scaling evidence.

Two further points come from the analysis. The fastest hybrid row (8x1) is not
extra parallelism: with one thread per rank it is MPI with an OpenMP loop of one
group, and its advantage over `bin/mpi` comes from the inlined analysis loop, not
from distribution, so the genuine hybrid choices (2x4 and 4x2) are statistically
tied. The false-sharing microbenchmark gives a median of 0.853 s for packed
counters and 0.189 s for padded counters at eight threads (800 million increments,
five runs), which is why every per-thread block in the production code is padded
to 256 bytes.

---

## 9. Machine used for the submitted results

Summary of `results/machine_info.txt`:

| Item | Value |
|---|---|
| CPU | Intel Xeon E3-1545M v5 @ 2.90 GHz |
| Cores / logical processors | 4 / 8 |
| RAM | 15.9 GiB |
| OS | Windows 11 Pro for Workstations 10.0.22631 (MSYS2 UCRT64) |
| Compiler | GCC 16.2.0 |
| MPI | Microsoft MPI 10.1.12498.52 |
| OpenMP | GCC libgomp, `omp_get_wtime()` |

Eight workers fit in the available logical processors, so no oversubscribed run
was needed. On a 2-core Colab VM, stop at 2 workers and add one oversubscribed
run, as the project document requires.

---

## 10. Report, guides and viva

* `report/report.pdf` (Markdown source in `report/report.md`)
* `docs/VIVA_PREP.md`: 55+ questions with model answers
* `docs/GUIDE_Sajidullah_4995.md`: deep MPI/hybrid/performance guide
* `docs/GUIDE_Hamza_4962.md`: beginner-friendly sequential/OpenMP/scripting guide
* `docs/GITHUB_PLAN_Sajidullah_4995.md`: dated commit plan for MPI/hybrid work
* `docs/GITHUB_PLAN_Hamza_4962.md`: dated commit plan for core/OpenMP/scripts
* `docs/COURSE_MAPPING.md`: lecture-by-lecture concept mapping
* `docs/DESIGN_DECISIONS.md`: why every non-obvious choice was made

Suggested 10-minute demo: run `bin/seq`, `bin/omp`, `bin/mpi` and `bin/hybrid`
on `medium.csv`, show the four outputs are identical (`diff`), then show the
speedup and read-vs-analysis graphs.

---

## 11. FAQ from the project document

**Can we use C++ or Python?** No. The four analysis versions are C11. Python
is used only to draw graphs from the measured CSV.

**Can we change the CSV format or convert to binary?** No for submitted results.
A binary format was not required and is not used.

**How is the highest mark found in MPI?** `MPI_MAXLOC` on `MPI_2INT` pairs
`(mark, roll*10+subject)`. MPI returns the largest mark and, on ties, the
smallest location. `MPI_MINLOC` does the same for the minimum. The rule is
asserted by the correctness tests against the sequential baseline.

**Is a slower MPI version wrong?** No. Process startup and scattering cost real
time; the report measures read/distribution time separately and explains it.

---

## 12. Troubleshooting

| Symptom | Fix |
|---|---|
| `mpicc: command not found` | install `openmpi-bin libopenmpi-dev`; on Windows use MSYS2 + MS-MPI (wrappers) |
| `mpirun` refuses to run as root | add `--allow-run-as-root`; scripts do this automatically |
| `not enough slots available` | add `--oversubscribe`; scripts do this automatically |
| OpenMP ignores `OMP_NUM_THREADS` | export it before the command; check `omp_get_max_threads()` |
| Results differ | run `make correctness`; never edit `stats.c` in only one version |
| `data/small.csv` missing | `make datasets-small` |
| Slow file reading dominates | expected: read time is serial and 220 MB for `large.csv`; the report analyses this |
| Timing resolution on Windows | `omp_get_wtime()` has ~1 ms granularity there; use medium/large for analysis |

---

## 13. Submission

```bash
make package GROUP=Group-01     # -> ../Group-01_ResultAnalysis.zip
```

The ZIP contains source, Makefile, scripts, docs, report, results (CSV, tables,
graphs, correctness logs) and this README. It excludes `data/*.csv`, `bin/`,
object files and temporary run outputs.

---

## 14. Academic integrity

All submitted code was written by the two group members; AI assistance is
documented in `docs/INTEGRITY_AND_AI_USE.md` according to course policy. Both
members can explain any part of the code in viva. See also
`CONTRIBUTION_STATEMENT.md`.
