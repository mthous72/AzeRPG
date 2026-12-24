"""Would meaning matching recall what the word search misses? (#1083)

Ranks the candidates of the memory search by embedding similarity to each
recall question, and compares the top 3 with the keyword search's on the same
candidates. It changes nothing in the app.

The candidates and questions come from the replay:

    $env:AZERPG_MEASURE_DUMP = '<folder>/dump.json'
    flutter test tool/measure/memory_probes_test.dart

Then, from client/, with an OpenRouter key in AZERPG_PLAYTEST_KEY (it costs
credits, well under a cent a model):

    python tool/measure/embedding_recall.py <folder>/dump.json <report.md>
"""

import json
import math
import os
import statistics
import sys
import urllib.request

MODELS = [
    "sentence-transformers/all-minilm-l6-v2",  # small enough for a phone
    "baai/bge-base-en-v1.5",  # mid-sized, could run on a phone
    "intfloat/e5-base-v2",  # mid-sized
    "thenlper/gte-base",  # mid-sized
    "baai/bge-m3",
    "openai/text-embedding-3-small",
    "google/gemini-embedding-001",
]
# What a model's authors say to put before a question and a stored text.
PREFIXES = {
    "baai/bge-base-en-v1.5": (
        "Represent this sentence for searching relevant passages: ",
        "",
    ),
    "intfloat/e5-base-v2": ("query: ", "passage: "),
}
TOKEN_CEILING = 100  # searchTokenCeiling in memory_search.dart
TOP = 3


def embed(model, texts, key):
    vectors, cost = [], 0.0
    for start in range(0, len(texts), 100):
        request = urllib.request.Request(
            "https://openrouter.ai/api/v1/embeddings",
            data=json.dumps(
                {"model": model, "input": texts[start : start + 100]}
            ).encode(),
            headers={
                "Authorization": f"Bearer {key}",
                "Content-Type": "application/json",
            },
        )
        with urllib.request.urlopen(request, timeout=120) as response:
            body = json.load(response)
        data = sorted(body["data"], key=lambda item: item["index"])
        for item in data:
            norm = math.sqrt(sum(x * x for x in item["embedding"])) or 1.0
            vectors.append([x / norm for x in item["embedding"]])
        cost += body.get("usage", {}).get("cost") or 0.0
    return vectors, cost


def holds(text, ask):
    lower = text.lower()
    return any(k.lower() in lower for k in [ask["needle"], *ask["answers"]])


def top_within_ceiling(ranked):
    chosen, tokens = [], 0
    for text in ranked:
        tokens += math.ceil((len(text) + 2) / 4)
        if len(chosen) >= TOP or (chosen and tokens > TOKEN_CEILING):
            break
        chosen.append(text)
    return chosen


def main():
    dump_path, report_path = sys.argv[1], sys.argv[2]
    key = os.environ["AZERPG_PLAYTEST_KEY"].strip()
    with open(dump_path, encoding="utf-8") as file:
        dump = json.load(file)
    stored = sorted({c for v in dump.values() for c in v["candidates"]})
    asked = sorted({a["action"] for v in dump.values() for a in v["asks"]})
    texts = stored + asked

    results, costs = {}, {}
    for model in MODELS:
        try:
            question, passage = PREFIXES.get(model, ("", ""))
            vectors, costs[model] = embed(
                model,
                [passage + t for t in stored] + [question + t for t in asked],
                key,
            )
        except Exception as error:  # report it and measure the others
            print(f"{model}: {type(error).__name__}: {error}")
            continue
        of = dict(zip(stored, vectors))
        question_of = dict(zip(asked, vectors[len(stored) :]))
        for turn, v in dump.items():
            for ask in v["asks"]:
                if not any(holds(c, ask) for c in v["candidates"]):
                    continue
                query = question_of[ask["action"]]
                ranked = sorted(
                    v["candidates"],
                    key=lambda c: -sum(x * y for x, y in zip(query, of[c])),
                )
                results.setdefault((model, turn, ask["wording"]), []).append(
                    {
                        "id": ask["id"],
                        "rank": next(
                            i + 1
                            for i, c in enumerate(ranked)
                            if holds(c, ask)
                        ),
                        "embedding": any(
                            holds(c, ask) for c in top_within_ceiling(ranked)
                        ),
                        "keyword": any(holds(c, ask) for c in ask["keyword"]),
                        "today": ask["inPrompt"],
                    }
                )
        print(f"{model}: done, ${costs[model]:.5f}")

    lines = [
        "# Embedding recall on the replay (#1083)",
        "",
        "Written by `client/tool/measure/embedding_recall.py`. Top 3 within "
        f"{TOKEN_CEILING} tokens. Asks whose detail no candidate holds are "
        "left out. \"Today\" is the whole prompt as the app builds it; "
        "\"today or embedding\" is what adding the matches would hold.",
        "",
        "| Model | Turn | Wording | Asks | Keyword top 3 | Embedding top 3 "
        "| Median rank | Today | Today or embedding |",
        "|---|---|---|---|---|---|---|---|---|",
    ]
    for (model, turn, wording), rows in results.items():
        lines.append(
            f"| {model} | {turn} | {wording} | {len(rows)} "
            f"| {sum(r['keyword'] for r in rows)} "
            f"| {sum(r['embedding'] for r in rows)} "
            f"| {statistics.median(r['rank'] for r in rows):g} "
            f"| {sum(r['today'] for r in rows)} "
            f"| {sum(r['today'] or r['embedding'] for r in rows)} |"
        )
    lines += ["", "## Other words at turn 300, rank of the detail", ""]
    models = [m for m in MODELS if (m, "300", "other") in results]
    lines.append("| Detail | " + " | ".join(models) + " |")
    lines.append("|---" * (len(models) + 1) + "|")
    for i, row in enumerate(results[(models[0], "300", "other")]):
        ranks = [str(results[(m, "300", "other")][i]["rank"]) for m in models]
        lines.append(f"| {row['id']} | " + " | ".join(ranks) + " |")
    lines += ["", "## Cost", ""]
    lines.append(
        f"{len(texts)} texts, {sum(map(len, texts))} characters, a model: "
        + ", ".join(f"{m} ${c:.5f}" for m, c in costs.items())
        + "."
    )
    with open(report_path, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines) + "\n")


main()
