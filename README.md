# Katabatic demo

Minimal repo for a live talk on **comparable evaluation**: same split, same evaluators, swap the model — TSTR scores only mean something next to a real baseline on the same test set.

## Prerequisites

- **macOS / Linux:** `make` (or run `bash scripts/setup.sh`)
- **Windows:** PowerShell 5.1+ — use `make setup`, `setup.bat`, or `powershell -File scripts/setup.ps1`

Setup **installs Python 3.11 automatically** if it is missing (Homebrew, apt/dnf/pacman, winget, Chocolatey, or [uv](https://github.com/astral-sh/uv) as fallback). No Poetry required.

## Quick start

**macOS / Linux / Git Bash**

```bash
make setup
source .venv/bin/activate
jupyter notebook notebook.ipynb
```

**Windows (cmd or PowerShell)**

```bat
setup.bat
.venv\Scripts\activate
jupyter notebook notebook.ipynb
```

Or: `make setup` if you have GNU Make (e.g. via Git for Windows).

The notebook is imports-only; run the live flow from [HINTS.md](HINTS.md) (preprocess → pipeline → metrics).

## Layout

| Path | Purpose |
|------|---------|
| `notebook.ipynb` | Import cell for the live session |
| `artifacts/` | Pipeline output (`datasets/`, `models/`, `evaluations/`, `registry/`) |
| `preprocessed_data/` | Output dir for optional live preprocess (see HINTS) |
| `raw_data/car.csv` | Raw UCI Car (optional; used in HINTS preprocess) |
| `HINTS.md` | Copy-paste blocks for the interactive segment |

## Main project

[Katabatic](https://github.com/atlas-research-labs/katabatic) — MIT.
