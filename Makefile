# =============================================================================
# CS-401 Parallel and Distributed Computing - Semester Project
# Parallel and Distributed Student Result Analysis System
#
# Targets: all gen datasets datasets-small datasets-medium datasets-large
#          seq omp mpi hybrid test correctness bench summarize plots report
#          package machine-info false-sharing clean
# =============================================================================

CC       = gcc
MPICC   ?= $(shell command -v mpicc 2>/dev/null || echo tools/mpicc)
MPIRUN  ?= $(shell command -v mpirun 2>/dev/null || command -v mpiexec 2>/dev/null || echo tools/mpirun)
CFLAGS   = -std=c11 -O2 -Wall -Wextra -Wpedantic
OMPFLAGS = -fopenmp
LDFLAGS  =
GROUP   ?= Group-01

ifeq ($(OS),Windows_NT)
EXE := .exe
else
EXE :=
endif

BIN     := bin
DATA    := data
CORE    := src/common.c src/stats.c src/output.c
HEADERS := src/common.h src/stats.h src/output.h

SEQ     := $(BIN)/seq$(EXE)
OMP     := $(BIN)/omp$(EXE)
MPIBIN  := $(BIN)/mpi$(EXE)
HYBRID  := $(BIN)/hybrid$(EXE)
GEN     := $(BIN)/gen_students$(EXE)

.PHONY: all gen seq omp mpi hybrid datasets datasets-small datasets-medium \
        datasets-large test correctness bench summarize plots report package \
        machine-info false-sharing clean

all: seq omp mpi hybrid

# ---------------------------------------------------------------- generator --
gen: $(GEN)

$(GEN): src/gen_students.c | $(BIN)
	$(CC) -std=c11 -O2 -Wall -Wextra -Wpedantic $< -o $@

# ------------------------------------------------------------------ binaries --
seq: $(SEQ)
omp: $(OMP)
mpi: $(MPIBIN)
hybrid: $(HYBRID)

$(SEQ): src/sequential.c $(CORE) $(HEADERS) | $(BIN)
	$(CC) $(CFLAGS) $(OMPFLAGS) $(LDFLAGS) $(CORE) src/sequential.c -o $@

$(OMP): src/openmp.c $(CORE) $(HEADERS) | $(BIN)
	$(CC) $(CFLAGS) $(OMPFLAGS) $(LDFLAGS) $(CORE) src/openmp.c -o $@

$(MPIBIN): src/mpi.c $(CORE) $(HEADERS) | $(BIN)
	$(MPICC) $(CFLAGS) $(LDFLAGS) $(CORE) src/mpi.c -o $@

$(HYBRID): src/hybrid.c $(CORE) $(HEADERS) | $(BIN)
	$(MPICC) $(CFLAGS) $(OMPFLAGS) $(LDFLAGS) $(CORE) src/hybrid.c -o $@

$(BIN):
	@mkdir -p $(BIN)

# ------------------------------------------------------------------ datasets --
datasets-small: gen
	@mkdir -p $(DATA)
	./$(GEN) 100000 $(DATA)/small.csv

datasets-medium: gen
	@mkdir -p $(DATA)
	./$(GEN) 1000000 $(DATA)/medium.csv

datasets-large: gen
	@mkdir -p $(DATA)
	./$(GEN) 10000000 $(DATA)/large.csv

datasets: datasets-small datasets-medium datasets-large

# ---------------------------------------------------------------------- tests --
test: all
	@echo "== sequential on small =="
	./$(SEQ) $(DATA)/small.csv
	@echo "== OpenMP 4 threads on small =="
	OMP_NUM_THREADS=4 ./$(OMP) $(DATA)/small.csv

correctness: all
	bash scripts/check_correctness.sh

bench: all
	bash scripts/run_benchmarks.sh

summarize:
	python3 scripts/summarize_results.py || python scripts/summarize_results.py

plots:
	python3 scripts/make_plots.py || python scripts/make_plots.py

report:
	bash scripts/make_report_pdf.sh

machine-info:
	bash scripts/machine_info.sh

# Supporting microbenchmark for the report's false-sharing discussion.
false-sharing: | $(BIN)
	$(CC) $(CFLAGS) $(OMPFLAGS) experiments/false_sharing.c -o $(BIN)/false_sharing$(EXE)
	./$(BIN)/false_sharing$(EXE) 100000000 > results/false_sharing.csv
	@echo "wrote results/false_sharing.csv"

package:
	bash scripts/package.sh

clean:
	rm -rf $(BIN) results/run_outputs report/report.html
	@echo "cleaned binaries and temporary outputs (data/ and results CSVs kept)"
