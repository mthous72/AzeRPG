"""Compressed models on this computer, and a similarity cut-off (#1085).

Ranks the replay's candidates (see embedding_recall.py for the dump) with
int8 ONNX models, and measures what a cut-off keeps of the hits and what it
adds on actions that ask about nothing stored. No network, no cost.

    python -m pip install onnxruntime tokenizers numpy
    python tool/measure/embedding_on_device.py <dump.json> <models> <report.md>

<models> holds a folder a model, each with model_quantized.onnx (from onnx/
of huggingface.co/Xenova/<folder>) and tokenizer.json.
"""

import json
import math
import sys
import time
from pathlib import Path

import numpy as np
import onnxruntime
from tokenizers import Tokenizer

# Folder -> (pooling, text put before a question).
MODELS = {
    "bge-small-en-v1.5": (
        "cls",
        "Represent this sentence for searching relevant passages: ",
    ),
    "bge-base-en-v1.5": (
        "cls",
        "Represent this sentence for searching relevant passages: ",
    ),
    "gte-small": ("mean", ""),
    "gte-base": ("mean", ""),
}

# Ordinary actions: none asks after anything the replay stores.
ORDINARY = """I stretch and yawn.
I look out of the window at the weather.
I order a bowl of hot stew.
I tie my boots and get up.
I smile and nod politely.
I wait a moment and say nothing.
I warm my hands by the fire.
I ask if there is somewhere to sit down.
I count slowly to ten to calm myself.
I hum an old song under my breath.
I wash my face in cold water.
I wish them a good night.
I brush the dust from my sleeves.
I take a long drink of water.
I shrug and change the subject.
I laugh at the joke.
I close my eyes and rest.
I thank them for their trouble.
I walk on without hurrying.
I sharpen my knife.
I fold my blanket neatly.
I listen carefully for footsteps.
I light a candle.
I check that my bag is closed.
I apologise for interrupting.
I feed a scrap of bread to a gull.
I ask what is for breakfast.
I step aside to let them pass.
I scratch my chin and think it over.
I button my coat against the cold.""".split("\n")

TOKEN_CEILING = 100  # searchTokenCeiling in memory_search.dart
TOP = 3


class Model:
    def __init__(self, folder, pooling):
        started = time.perf_counter()
        self.session = onnxruntime.InferenceSession(
            str(folder / "model_quantized.onnx"),
            providers=["CPUExecutionProvider"],
        )
        self.load_seconds = time.perf_counter() - started
        self.tokenizer = Tokenizer.from_file(str(folder / "tokenizer.json"))
        self.tokenizer.enable_truncation(512)
        self.tokenizer.no_padding()
        self.pooling = pooling
        self.inputs = {i.name for i in self.session.get_inputs()}

    def __call__(self, text):
        # One text a run: padding changes what an int8 model returns.
        ids = np.array([self.tokenizer.encode(text).ids], dtype=np.int64)
        feed = {
            "input_ids": ids,
            "attention_mask": np.ones_like(ids),
            "token_type_ids": np.zeros_like(ids),
        }
        hidden = self.session.run(
            None, {k: v for k, v in feed.items() if k in self.inputs}
        )[0][0]
        vector = hidden[0] if self.pooling == "cls" else hidden.mean(axis=0)
        return vector / np.linalg.norm(vector)


def holds(text, ask):
    lower = text.lower()
    return any(k.lower() in lower for k in [ask["needle"], *ask["answers"]])


def chosen(candidates, scores, floor=-1.0):
    out, tokens = [], 0
    for i in np.argsort(-scores):
        if scores[i] < floor or len(out) >= TOP:
            break
        tokens += math.ceil((len(candidates[i]) + 2) / 4)
        if out and tokens > TOKEN_CEILING:
            break
        out.append(i)
    return out


def main():
    dump = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    root = Path(sys.argv[2])
    recall = [
        "| Model | File MB | Turn 100 | Turn 200 | Turn 300 "
        "| Own words at 300 |",
        "|---|---|---|---|---|---|",
    ]
    cut = [
        "| Model | Cut-off | Other-word hits kept | Own-word hits kept "
        "| Lines added per ordinary action |",
        "|---|---|---|---|---|",
    ]
    speed = ["| Model | Load s | ms a text |", "|---|---|---|"]
    stored = sorted({c for v in dump.values() for c in v["candidates"]})
    for name, (pooling, prefix) in MODELS.items():
        model = Model(root / name, pooling)
        started = time.perf_counter()
        of = {c: model(c) for c in stored}
        each = (time.perf_counter() - started) / len(stored)
        speed.append(
            f"| {name} | {model.load_seconds:.2f} | {each * 1000:.1f} |"
        )
        cells, own_cell, at_300 = [], "", []
        for turn, v in dump.items():
            candidates = v["candidates"]
            matrix = np.array([of[c] for c in candidates])
            hits = {"own": 0, "other": 0}
            total = {"own": 0, "other": 0}
            for ask in v["asks"]:
                if not any(holds(c, ask) for c in candidates):
                    continue
                scores = matrix @ model(prefix + ask["action"])
                total[ask["wording"]] += 1
                hits[ask["wording"]] += any(
                    holds(candidates[i], ask)
                    for i in chosen(candidates, scores)
                )
                if turn == "300":
                    at_300.append((ask, candidates, scores))
            cells.append(f"{hits['other']}/{total['other']}")
            own_cell = f"{hits['own']}/{total['own']}"
        size = (root / name / "model_quantized.onnx").stat().st_size / 1e6
        recall.append(
            f"| {name} | {size:.0f} | " + " | ".join(cells) + f" | {own_cell} |"
        )

        candidates = dump["300"]["candidates"]
        matrix = np.array([of[c] for c in candidates])
        ordinary = [matrix @ model(prefix + a) for a in ORDINARY]
        best = [float(s.max()) for s in ordinary]
        # No cut-off, then cut-offs that leave 50%, 25%, 10% and none of the
        # ordinary actions with a line.
        floors = [-1.0] + [
            float(np.quantile(best, q)) + 1e-4 for q in (0.5, 0.75, 0.9, 1)
        ]
        for floor in floors:
            kept = {"own": 0, "other": 0}
            total = {"own": 0, "other": 0}
            for ask, texts, scores in at_300:
                total[ask["wording"]] += 1
                kept[ask["wording"]] += any(
                    holds(texts[i], ask) for i in chosen(texts, scores, floor)
                )
            added = sum(
                len(chosen(candidates, s, floor)) for s in ordinary
            ) / len(ordinary)
            label = "none" if floor < 0 else f"{floor:.3f}"
            cut.append(
                f"| {name} | {label} | {kept['other']}/{total['other']} "
                f"| {kept['own']}/{total['own']} | {added:.1f} |"
            )
        print(name, "done")

    Path(sys.argv[3]).write_text(
        "\n".join(
            [
                "# Compressed embedding models on the replay (#1085)",
                "",
                "Written by `client/tool/measure/embedding_on_device.py`, on "
                "a desktop CPU.",
                "",
                "## Other words: detail in the top 3",
                "",
                *recall,
                "",
                "## Cut-off, at turn 300",
                "",
                f"{len(ORDINARY)} ordinary actions that ask about nothing "
                "stored.",
                "",
                *cut,
                "",
                "## Speed here (all cores)",
                "",
                *speed,
                "",
            ]
        ),
        encoding="utf-8",
        newline="\n",
    )


main()
