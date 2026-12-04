# Academic Integrity and Use of AI Tools

## Course rules reproduced from the project document

* Groups **may discuss ideas**, but every line of submitted code must be
  written by the group.
* Code shared between groups receives **zero for all groups involved**.
* AI tools must be used according to course policy.
* The group must **document AI assistance**.
* Both members must understand all code and be able to explain it in viva.
* These guides are for learning and explanation, **not** for hiding a lack of
  understanding.

## Course policy applied here

The project statement requires AI tools to be used **according to course
policy** and requires the group to **document AI assistance**. No separate
tool-specific policy text was supplied with the statement, so this document
takes the conservative reading: assistance is disclosed, every submitted line
is reviewed and owned by a group member, and both members can explain and
reproduce the work without the tool. If the instructor publishes a stricter
policy (for example, a ban on generated code), the group will follow it and
remove any affected material before submission.

---

## Disclosure log

| Date | Tool / assistance | What it was used for | Who reviewed it |
|---|---|---|---|
| during project | AI coding assistant (Qoder) | scaffolding the repository, drafting the four C implementations, scripts, report and guides under the group's direction | Sajidullah Khan (MPI/hybrid/analysis), Hamza Tahir (seq/OpenMP/scripts) |

**Honest summary.** The repository was produced with substantial AI assistance.
Both members are responsible for reading every file, re-typing or rewriting the
parts they present, and being able to derive the algorithms on a whiteboard.
Presenting code you cannot explain is a viva risk and an integrity violation.

---

## What each member must be able to defend without notes

**Both members**

* the eight statistics and every tie rule,
* why sums are `long long` and division happens once,
* the canonical output format and how correctness is diffed,
* speedup/efficiency formulas and the read-vs-analysis distinction,
* how to build, run and package from a clean checkout.

**Sajidullah**

* uneven `Scatterv` counts/displacements; why marks counts are ×5,
* `MPI_Reduce(MPI_SUM)`, `MAXLOC`/`MINLOC` tie semantics, `Gather` of Top 10,
* `MPI_THREAD_FUNNELED` and why master-thread-only calls are sufficient,
* slowest-rank timing, Amdahl estimate, communication cost, false sharing.

**Hamza**

* the reader's buffer/parse/grow strategy and malformed-line handling,
* the sequential single pass and integer accumulation,
* OpenMP fork-join, `reduction`, per-thread aggregates, merge,
* benchmark script, median computation, graph generation, machine info.

## Practical anti-plagiarism rules for the group

1. Do not copy code from another group, a website, or an AI answer verbatim
   without understanding and adapting it; the course treats identical code as
   shared code.
2. Keep this repository private during the semester.
3. If you pair-program, both members must be able to reproduce the code alone.
4. Keep the git history (or dated notes) showing incremental work.
5. Disclose assistance honestly; a disclosed tool is not a violation, a hidden
   one can be.
