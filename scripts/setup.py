#!/usr/bin/env python3
"""Create .venv, install demo dependencies, register Jupyter kernel."""
from __future__ import annotations

import argparse
import platform
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VENV = ROOT / ".venv"
KERNEL_NAME = "katabatic-demo"
KERNEL_DISPLAY = "Katabatic Demo"


def venv_python() -> Path:
    if platform.system() == "Windows":
        return VENV / "Scripts" / "python.exe"
    return VENV / "bin" / "python"


def require_python_311() -> None:
    if sys.version_info[:2] != (3, 11):
        raise SystemExit(
            f"Python 3.11.x required (got {sys.version}). "
            "Re-run via scripts/setup.sh or scripts/setup.ps1 to install it."
        )


def create_venv() -> None:
    if VENV.exists():
        shutil.rmtree(VENV)
    subprocess.check_call([sys.executable, "-m", "venv", str(VENV)], cwd=ROOT)


def pip_install(*args: str) -> None:
    py = venv_python()
    subprocess.check_call([str(py), "-m", "pip", "install", *args], cwd=ROOT)


def register_kernel() -> None:
    py = venv_python()
    subprocess.check_call(
        [
            str(py),
            "-m",
            "ipykernel",
            "install",
            "--user",
            "--name",
            KERNEL_NAME,
            f"--display-name={KERNEL_DISPLAY}",
        ],
        cwd=ROOT,
    )


def run_setup() -> None:
    require_python_311()
    print(f"Using {sys.executable} ({sys.version.split()[0]})")
    create_venv()
    pip_install("--upgrade", "pip")
    pip_install("katabatic-test[ganblr,eval]")
    pip_install("notebook", "ipykernel")
    register_kernel()
    py = venv_python()
    print()
    print("Setup complete.")
    print()
    if platform.system() == "Windows":
        print(f"  {VENV}\\Scripts\\activate")
        print(f"  {py} -m jupyter notebook notebook.ipynb")
    else:
        print("  source .venv/bin/activate")
        print("  jupyter notebook notebook.ipynb")


def run_clean() -> None:
    if VENV.exists():
        shutil.rmtree(VENV)
        print(f"Removed {VENV}")
    else:
        print("No .venv to remove.")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--clean", action="store_true")
    args = parser.parse_args()
    if args.clean:
        run_clean()
    else:
        run_setup()


if __name__ == "__main__":
    main()
