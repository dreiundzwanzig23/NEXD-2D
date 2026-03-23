#!/usr/bin/env python3

import argparse
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[2]


def replace_key(text: str, key: str, value: str) -> str:
    pattern = re.compile(rf"^({re.escape(key)}\s*=\s*).*$", re.MULTILINE)
    if not pattern.search(text):
        return text
    return pattern.sub(rf"\g<1>{value}", text)


def patch_parfile(parfile: Path, nproc: int, nt: int, disable_movie: bool) -> None:
    text = parfile.read_text()
    text = replace_key(text, "nproc", f"{nproc}")
    text = replace_key(text, "autont", ".false.")
    text = replace_key(text, "nt", f"{nt}")
    if disable_movie:
        text = replace_key(text, "movie", ".false.")
        text = replace_key(text, "save_movie_trimesh", ".false.")
        text = replace_key(text, "save_movie_points", ".false.")
    parfile.write_text(text)


def stage_binaries(example_dir: Path) -> None:
    bindir = example_dir / "bin"
    bindir.mkdir(exist_ok=True)
    for binary in ("mesher", "solver", "movie"):
        source = REPO_ROOT / "bin" / binary
        if not source.exists():
            raise FileNotFoundError(f"Missing binary: {source}")
        shutil.copy2(source, bindir / binary)


def stage_out_inputs(example_dir: Path) -> None:
    outdir = example_dir / "out"
    outdir.mkdir(exist_ok=True)
    for filename in ("parfile", "stations", "source"):
        source = example_dir / "data" / filename
        if source.exists():
            shutil.copy2(source, outdir / filename)


def run(cmd: list[str], cwd: Path) -> None:
    print("+", " ".join(cmd))
    subprocess.run(cmd, cwd=cwd, check=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="Run a disposable NEXD-2D smoke example.")
    parser.add_argument("example", help="Path to the bundled example directory.")
    parser.add_argument("--nproc", type=int, default=2, help="MPI ranks for the smoke run.")
    parser.add_argument("--nt", type=int, default=100, help="Time steps for the smoke run.")
    parser.add_argument("--keep-temp", action="store_true", help="Keep the temporary run directory.")
    parser.add_argument("--keep-movie", action="store_false", dest="disable_movie", help="Keep movie output enabled in the disposable run.")
    parser.set_defaults(disable_movie=True)
    args = parser.parse_args()

    source_example = (REPO_ROOT / args.example).resolve()
    if not source_example.exists():
        raise FileNotFoundError(f"Example directory not found: {source_example}")

    tmpdir = Path(tempfile.mkdtemp(prefix="nexd-smoke-"))
    run_dir = tmpdir / source_example.name
    shutil.copytree(source_example, run_dir)

    try:
        patch_parfile(run_dir / "data" / "parfile", args.nproc, args.nt, args.disable_movie)
        stage_binaries(run_dir)
        stage_out_inputs(run_dir)

        run(["./bin/mesher"], run_dir)
        run(["mpirun", "-np", str(args.nproc), "bin/solver"], run_dir)
        print(f"Smoke run completed in {run_dir}")
    except Exception:
        print(f"Smoke run failed in {run_dir}")
        raise
    finally:
        if not args.keep_temp:
            shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    main()
