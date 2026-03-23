# Repository Guidelines

## Project Structure & Module Organization
Core solver code lives in `src/`. Most Fortran modules follow the `*Mod.f90` pattern, while entry points are `program_mesher.f90`, `program_solver.f90`, and `program_movie.f90`. Legacy support code and shared utilities are under `src/include/`. Build artifacts are written to `bin/`, `obj/`, and `mod/`.

Example models and verification cases live in `simulations/` (for example `simulations/lambs`, `simulations/example_poro`, and `simulations/example_inversion`). Utility scripts are in `tools/scripts/`. User documentation is maintained in `doc/tex/`, with the generated manual at `doc/manual.pdf`.

## Build, Test, and Development Commands
Adjust compiler, flags, and METIS paths in `Makefile` before building.

- `make all`: build `bin/mesher`, `bin/solver`, and `bin/movie`.
- `make clean`: remove compiled objects, modules, binaries, and `make.incdep`.
- `cd simulations/lambs && ./process.sh`: compile, copy binaries into the example, and run preprocessing.
- `cd simulations/example_poro && ./test.sh`: run a full example flow including `mesher`, `mpirun`, and `movie`.
- `mpirun -np 3 bin/solver`: run the solver manually after preprocessing.

## Coding Style & Naming Conventions
Follow the existing Fortran style instead of introducing a new one. Use 4-space indentation, keep `implicit none`, and preserve the current lowercase `use`/`call` style. Name modules `SomethingMod`, main programs `program_<tool>.f90`, and helper scripts with descriptive snake_case names such as `create_sources.py`.

There is no repository formatter or linter configured. Keep changes minimal, retain file headers where present, and avoid unrelated whitespace churn.

## Testing Guidelines
This repository uses example-based validation rather than a unit-test framework. For solver or meshing changes, run at least one affected case from `simulations/` and confirm expected output files are produced in `out/` or `inversion/`. Prefer lightweight examples for quick checks, then use a closer physics case before merging substantial numerical changes.

Do not commit generated files from `bin/`, `obj/`, `mod/`, or `simulations/*/out/`.

## Commit & Pull Request Guidelines
The visible history uses short, direct subjects such as `release version: v0.4.1`. Keep commit titles concise and imperative, and separate build-system changes from physics or solver logic when possible.

Pull requests should state the scientific or numerical motivation, list the example(s) run for validation, and note any `Makefile` or dependency changes. Include plots or output snippets when behavior or wavefields change materially.
