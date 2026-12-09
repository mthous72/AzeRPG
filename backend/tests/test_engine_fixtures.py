"""The shared engine fixtures hold what this engine gives (#262).

The device runs a Dart port of the engine, and
`client/test/engine/parity_test.dart` checks the port against the same files.
A failure here means the engine or a model changed: run
`python tools/engine_fixtures.py`, then the client's engine tests.
"""

import importlib.util
import json
import sys
import warnings
from pathlib import Path
from types import ModuleType
from typing import Any

import pytest


def _load_tool() -> ModuleType:
    path = Path(__file__).resolve().parents[1] / "tools" / "engine_fixtures.py"
    spec = importlib.util.spec_from_file_location("engine_fixtures", path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


tool = _load_tool()
FILES = sorted(path for path in tool.FIXTURES.glob("*.json") if path.name != "schemas.json")


def _cases(path: Path) -> list[dict[str, Any]]:
    cases: list[dict[str, Any]] = json.loads(path.read_text(encoding="ascii"))["cases"]
    return cases


def test_every_file_of_cases_is_written_by_the_tool() -> None:
    assert [path.stem for path in FILES] == sorted(tool.fixture_files())


@pytest.mark.parametrize("path", FILES, ids=lambda path: path.stem)
def test_files_hold_the_tools_cases(path: Path) -> None:
    written = [(item["name"], item["op"], item["input"]) for item in _cases(path)]
    current = [
        (item["name"], item["op"], json.loads(json.dumps(item["input"])))
        for item in tool.fixture_files()[path.stem]
    ]
    assert written == current, "run python tools/engine_fixtures.py"


@pytest.mark.parametrize("path", FILES, ids=lambda path: path.stem)
def test_engine_gives_the_expected_results(path: Path) -> None:
    for item in _cases(path):
        with warnings.catch_warnings():
            # A copy made with model_copy holds plain text where a model holds an enum.
            warnings.simplefilter("ignore", UserWarning)
            actual = tool.run_masked(item["op"], item["input"])
        assert actual == item["expected"], f"{path.stem}: {item['name']}"


def test_schema_descriptions_are_current() -> None:
    written = json.loads((tool.FIXTURES / "schemas.json").read_text(encoding="ascii"))
    assert written == json.loads(json.dumps(tool.describe_schemas())), (
        "run python tools/engine_fixtures.py"
    )


def test_masking_names_each_made_up_id_once() -> None:
    first = {"a": "11111111-1111-4111-8111-111111111111", "b": ["x", "2026-01-01T00:00:00Z"]}
    second = {"a": "22222222-2222-4222-8222-222222222222", "b": ["x", "2026-01-01T00:00:01Z"]}
    assert tool.mask_generated(first, second) == {"a": "<id:1>", "b": ["x", "<now>"]}
    assert tool.mask_generated({"a": first["a"], "c": first["a"]}, {"a": second["a"], "c": second["a"]}) == {
        "a": "<id:1>",
        "c": "<id:1>",
    }
    with pytest.raises(TypeError, match="differ between runs"):
        tool.mask_generated({"a": 1}, {"a": 2})
