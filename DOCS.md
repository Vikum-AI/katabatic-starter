# Live demo documentation

Copy-paste blocks for the interactive segment. Paths are relative to the repo root.

`artifacts/` starts empty (`.gitkeep` only). Run the pipeline below to populate splits, models, and evaluations.

---

## Install

Cross-platform (installs Python 3.11 if needed):

```bash
make setup
# or: bash scripts/setup.sh
# Windows: setup.bat  or  powershell -File scripts/setup.ps1
```

Manual equivalent after Python 3.11 is available:

```bash
python3.11 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install --upgrade pip
pip install 'katabatic-test[ganblr,eval]'
pip install notebook ipykernel
python -m ipykernel install --user --name=katabatic-demo --display-name="Katabatic Demo"
```

---

## Preprocess (raw → discrete CSV)

```python
from katabatic.utils.preprocess import preprocess_tabular

preprocess_tabular("raw_data/car.csv", "preprocessed_data/car.csv")
```

---

## Full pipeline (artifact mode)

```python
from katabatic.artifacts import LocalArtifactStore
from katabatic.models.ganblr.models import GANBLR
from katabatic.pipeline.train_test_split.pipeline import TrainTestSplitPipeline

store = LocalArtifactStore("artifacts")
pipeline = TrainTestSplitPipeline(model=GANBLR())
results = pipeline.run(
    input_csv="preprocessed_data/car.csv",
    dataset_name="car",
    artifact_store=store,
    model_name="ganblr",
    model_kwargs={"train_epochs": 60},
)
print(results)
```

---

## Load TSTR metrics from disk

After a pipeline run, discover the latest evaluation folder:

```python
import json
from pathlib import Path

eval_dir = sorted(Path("artifacts/evaluations").glob("ganblr_car_train-*"))[-1]
metrics_path = eval_dir / "tstr_metrics.json"
with metrics_path.open() as f:
    tstr_metrics = json.load(f)
print(json.dumps(tstr_metrics, indent=2))
```

Or use refs returned by `pipeline.run()`:

```python
ds_ref = results["dataset_ref"]
mr = results["model_ref"]
metrics_path = Path("artifacts") / "evaluations" / f"ganblr_car_{mr.train_run_id}" / "tstr_metrics.json"
```

---

## Re-run TSTR (synthetic train → real test)

```python
from katabatic.artifacts import LocalArtifactStore
from katabatic.evaluate.tstr.evaluation import TSTREvaluation

store = LocalArtifactStore("artifacts")
ds_ref = results["dataset_ref"]
mr = results["model_ref"]

evaluator, ev_ref = TSTREvaluation.from_artifact(store, mr, ds_ref)
metrics = evaluator.evaluate()
print(metrics)
```

---

## Real vs synthetic vs augmented (same test set)

```python
import pandas as pd
from pathlib import Path
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score, f1_score

split = Path("artifacts/datasets/car") / sorted(Path("artifacts/datasets/car").glob("split-*"))[-1].name
synth = sorted(Path("artifacts/models").glob("ganblr_car_train-*"))[-1] / "synthetic"

x_train = pd.read_csv(split / "train/x_train.csv")
y_train = pd.read_csv(split / "train/y_train.csv").iloc[:, 0]
x_test = pd.read_csv(split / "test/x_test.csv")
y_test = pd.read_csv(split / "test/y_test.csv").iloc[:, 0]
x_synth = pd.read_csv(synth / "x_synth.csv")
y_synth = pd.read_csv(synth / "y_synth.csv").iloc[:, 0]

clf = RandomForestClassifier(n_estimators=100, random_state=42)

def score(x_tr, y_tr):
    clf.fit(x_tr, y_tr)
    pred = clf.predict(x_test)
    return {"accuracy": accuracy_score(y_test, pred), "f1": f1_score(y_test, pred, average="weighted")}

print("real:", score(x_train, y_train))
print("synthetic:", score(x_synth, y_synth))
print("augmented:", score(pd.concat([x_train, x_synth]), pd.concat([y_train, y_synth])))
```

---

## Model swap (one line)

```python
from katabatic.models.ganblr.models import GANBLR
from katabatic.pipeline.train_test_split.pipeline import TrainTestSplitPipeline

TrainTestSplitPipeline(model=GANBLR())  # swap GANBLR for another Model subclass
```

---

## Scaffold a custom model (`katabatic init-model`)

```bash
katabatic init-model mymodel
```

Stub implements `train`, `sample`, and `evaluate` on `katabatic.models.base_model.Model`. Wire it in:

```python
from katabatic.pipeline.train_test_split.pipeline import TrainTestSplitPipeline
from mymodel.models import MyModel  # after you implement the scaffold

TrainTestSplitPipeline(model=MyModel())
```
