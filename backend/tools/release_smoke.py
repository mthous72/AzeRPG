"""Release recovery smoke run: the real backend process against a failing provider.

This starts the backend the way a release runs it (``uvicorn
app.main:create_app --factory`` in its own process, with a file database and
backend provider mode) and points it at ``fake_openrouter``. It then plays turns
through each failure, checks what the player would see, restarts the backend in
the middle of a turn, and checks that the turn recovers.

    python tools/release_smoke.py --report release-smoke.json

Exit status is 0 when every check passes. The report lists each check.
``tests/test_release_recovery_smoke.py`` runs the same thing under pytest.
"""

import argparse
import json
import os
import socket
import subprocess
import sys
import tempfile
import time
import uuid
from collections.abc import Callable, Iterator
from contextlib import contextmanager
from dataclasses import asdict, dataclass, field
from pathlib import Path

import httpx

BACKEND_DIR = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(BACKEND_DIR))
import fake_openrouter

from app.api.sse import STATE_MARKER

INPUT_MARKER = "smoke-input-lantern"


def key(scenario: str) -> str:
    return f"sk-smoke-{scenario}-{uuid.uuid4().hex[:12]}"


@dataclass
class Check:
    name: str
    passed: bool
    detail: str = ""


@dataclass
class Report:
    checks: list[Check] = field(default_factory=list)

    @property
    def passed(self) -> bool:
        return bool(self.checks) and all(check.passed for check in self.checks)

    def check(self, name: str, condition: bool, detail: str = "") -> bool:
        self.checks.append(Check(name, bool(condition), "" if condition else detail))
        return bool(condition)

    def to_json(self) -> str:
        return json.dumps(
            {"passed": self.passed, "checks": [asdict(check) for check in self.checks]},
            indent=2,
        )


@dataclass
class TurnResult:
    status: int
    text: str
    events: list[tuple[str, dict[str, object]]]

    @property
    def completed(self) -> bool:
        return any(name == "complete" for name, _ in self.events)

    @property
    def error(self) -> dict[str, object] | None:
        return next((data for name, data in self.events if name == "error"), None)

    @property
    def narration(self) -> str:
        return "".join(
            str(data.get("text", ""))
            for name, data in self.events
            if name == "message" and not str(data.get("text", "")).startswith(STATE_MARKER)
        )


def _parse_sse(text: str) -> list[tuple[str, dict[str, object]]]:
    events = []
    for block in text.replace("\r\n", "\n").split("\n\n"):
        name, data = "message", []
        for line in block.split("\n"):
            if line.startswith("event:"):
                name = line[6:].strip()
            elif line.startswith("data:"):
                data.append(line[5:].strip())
        if data:
            events.append((name, json.loads("\n".join(data))))
    return events


def _free_port() -> int:
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port: int = sock.getsockname()[1]
        return port


class Backend:
    """The backend in its own process, restartable on the same database."""

    def __init__(self, workdir: Path, provider_url: str) -> None:
        self.workdir = workdir
        self.port = _free_port()
        self.url = f"http://127.0.0.1:{self.port}"
        self.log_path = workdir / "backend.log"
        self.env = {
            **os.environ,
            "AZERPG_ENVIRONMENT": "development",
            "AZERPG_PROVIDER_MODE": "backend",
            "AZERPG_OPENROUTER_API_KEY": "",
            "AZERPG_OPENROUTER_BASE_URL": provider_url,
            "AZERPG_OPENROUTER_TIMEOUT": "1.5",
            "AZERPG_OPENROUTER_RETRIES": "1",
            "AZERPG_LOG_LEVEL": "DEBUG",
        }
        self.process: subprocess.Popen[bytes] | None = None

    def start(self) -> None:
        log = self.log_path.open("ab")
        self.process = subprocess.Popen(
            [
                sys.executable, "-m", "uvicorn", "app.main:create_app", "--factory",
                "--app-dir", str(BACKEND_DIR), "--host", "127.0.0.1", "--port", str(self.port),
            ],
            # The default database, ./azerpg.db, lands in the work folder.
            cwd=self.workdir,
            env=self.env,
            stdout=log,
            stderr=subprocess.STDOUT,
        )
        log.close()
        deadline = time.monotonic() + 30
        while time.monotonic() < deadline:
            if self.process.poll() is not None:
                raise RuntimeError(f"backend exited early; see {self.log_path}")
            try:
                if httpx.get(f"{self.url}/api/v1/health", timeout=1).status_code == 200:
                    return
            except httpx.HTTPError:
                time.sleep(0.1)
        raise RuntimeError("backend did not become healthy in 30 seconds")

    def kill(self) -> None:
        """Stop the process at once, as a crash or a force-stop would."""
        if self.process is not None:
            self.process.kill()
            self.process.wait(10)
            self.process = None

    def logs(self) -> str:
        return self.log_path.read_text(encoding="utf-8", errors="replace")


class Player:
    """What the client does, over plain HTTP."""

    def __init__(self, backend: Backend) -> None:
        self.backend = backend

    def setup_campaign(self) -> str:
        with httpx.Client(base_url=self.backend.url, timeout=10) as client:
            ids = {}
            for role, name in (("user", "Ari"), ("npc", "Mara")):
                character = {"id": str(uuid.uuid4()), "name": name, "role": role}
                response = client.post(
                    "/api/v1/characters", json={"character": character, "expected_role": role}
                )
                response.raise_for_status()
                ids[role] = character["id"]
            response = client.post("/api/v1/campaigns", json={
                "title": "Release smoke",
                "premise": "A harbour town at dusk.",
                "user_character_id": ids["user"],
                "primary_npc_id": ids["npc"],
            })
            response.raise_for_status()
            campaign_id: str = response.json()["id"]
            return campaign_id

    def turn(self, campaign_id: str, api_key: str | None, turn_id: str | None = None,
             on_first_text: Callable[[], None] | None = None) -> TurnResult:
        headers = {"X-Request-ID": f"smoke-{uuid.uuid4().hex[:8]}"}
        if api_key:
            headers["X-OpenRouter-Key"] = api_key
        body: dict[str, object] = {"player_input": f"Ring the bell. {INPUT_MARKER}"}
        if turn_id:
            body["turn_id"] = turn_id
        chunks: list[str] = []
        try:
            with httpx.stream(
                "POST", f"{self.backend.url}/api/v1/campaigns/{campaign_id}/turns/stream",
                json=body, headers=headers, timeout=30,
            ) as response:
                for text in response.iter_text():
                    chunks.append(text)
                    if on_first_text is not None and '"text"' in "".join(chunks):
                        on_first_text()
                        on_first_text = None
                status = response.status_code
        except httpx.HTTPError:
            # The connection dropped mid-turn: what the client sees in a crash.
            status = 0
        text = "".join(chunks)
        try:
            events = _parse_sse(text) if status == 200 else []
        except json.JSONDecodeError:
            events = []
        return TurnResult(status, text, events)

    def saved_turns(self, campaign_id: str) -> list[dict[str, object]]:
        response = httpx.get(f"{self.backend.url}/api/v1/campaigns/{campaign_id}/turns", timeout=10)
        response.raise_for_status()
        turns: list[dict[str, object]] = response.json()
        return turns


# (scenario, expected error code, words the player must see)
FAILURES = [
    ("auth", "provider_auth", "Check it in OpenRouter settings"),
    ("payment", "provider_payment_required", "Add credit"),
    ("rate_limit", "provider_rate_limited", "Wait a moment and try again"),
    ("unavailable", "provider_unavailable", "Try again shortly"),
    ("timeout", "provider_timeout", "did not respond in time"),
    ("malformed", "provider_malformed_stream", "invalid stream data. Try again"),
    ("disconnect", "provider_disconnected", "lost mid-reply. Try again"),
    ("cut", "provider_truncated", "Raise the campaign's max output tokens"),
]


def _safe(report: Report, name: str, result: TurnResult, secret: str) -> None:
    report.check(f"{name}: key not shown", secret not in result.text, "the key reached the player")
    report.check(
        f"{name}: prompt not shown", INPUT_MARKER not in result.text and "SX-5" not in result.text,
        "prompt text reached the player",
    )
    report.check(f"{name}: no internals shown", "Traceback" not in result.text, result.text[:200])


def run(workdir: Path) -> Report:
    report = Report()
    fake = fake_openrouter.start(slow_seconds=4.0)
    backend = Backend(workdir, fake.base_url)
    used_keys: list[str] = []
    try:
        backend.start()
        player = Player(backend)
        campaign_id = player.setup_campaign()
        _check_failures(report, player, campaign_id, used_keys)
        ok = _check_retry_and_recovery(report, player, fake, campaign_id, used_keys)
        _check_restart(report, player, backend, fake, campaign_id, ok, used_keys)
    except Exception as exc:  # noqa: BLE001 - report any harness failure as a check
        report.check("smoke run finished", False, f"{type(exc).__name__}: {exc}")
    finally:
        backend.kill()
        fake.release_hang.set()
        fake.shutdown()
        fake.server_close()
    _check_logs(report, backend, used_keys)
    return report


def _check_failures(
    report: Report, player: Player, campaign_id: str, used_keys: list[str]
) -> None:
    """Each provider failure fails the turn with its code and a safe message."""
    for scenario, code, advice in FAILURES:
        secret = key(scenario)
        used_keys.append(secret)
        result = player.turn(campaign_id, secret)
        error = result.error or {}
        report.check(f"{scenario}: turn fails", not result.completed and bool(error),
                     f"status {result.status}: {result.text[:200]}")
        report.check(f"{scenario}: code {code}", error.get("code") == code, str(error))
        report.check(f"{scenario}: actionable message", advice in str(error.get("error")),
                     str(error.get("error")))
        _safe(report, scenario, result, secret)
    report.check("failed turns are not saved", player.saved_turns(campaign_id) == [],
                 "a failed turn was saved")


def _check_retry_and_recovery(
    report: Report,
    player: Player,
    fake: fake_openrouter.FakeOpenRouter,
    campaign_id: str,
    used_keys: list[str],
) -> str:
    """A transient 503 is retried, and a normal turn completes after the failures.

    Returns the working key, for the restart checks.
    """
    flaky = key("flaky")
    used_keys.append(flaky)
    result = player.turn(campaign_id, flaky)
    report.check("retry: a transient 503 is retried and the turn completes",
                 result.completed and fake.requests["flaky"] == 2,
                 f"requests={fake.requests['flaky']} {result.text[:200]}")
    _safe(report, "retry", result, flaky)

    ok = key("ok")
    used_keys.append(ok)
    result = player.turn(campaign_id, ok)
    report.check("recovery: after the failures a normal turn completes",
                 result.completed and "the gate opens" in result.narration, result.text[:200])
    return ok


def _check_restart(
    report: Report,
    player: Player,
    backend: Backend,
    fake: fake_openrouter.FakeOpenRouter,
    campaign_id: str,
    ok: str,
    used_keys: list[str],
) -> None:
    """The backend dies while a turn is streaming; retrying recovers the turn once."""
    turn_id = str(uuid.uuid4())
    hang = key("hang")
    used_keys.append(hang)
    interrupted = player.turn(campaign_id, hang, turn_id, on_first_text=backend.kill)
    fake.release_hang.set()
    report.check("restart: the interrupted turn did not complete", not interrupted.completed,
                 interrupted.text[:200])
    backend.start()
    report.check("restart: campaign and earlier turns survive",
                 len(player.saved_turns(campaign_id)) == 2,
                 str(len(player.saved_turns(campaign_id))))
    retried = player.turn(campaign_id, ok, turn_id)
    report.check("restart: retrying the interrupted turn completes it", retried.completed,
                 retried.text[:200])
    replay = player.turn(campaign_id, None, turn_id)
    report.check("restart: retrying again replays the saved turn without a key",
                 replay.completed and replay.narration == retried.narration,
                 replay.text[:200])
    turns = player.saved_turns(campaign_id)
    report.check("restart: the interrupted turn is saved exactly once",
                 [t["id"] for t in turns].count(turn_id) == 1 and len(turns) == 3,
                 str([t["id"] for t in turns]))


def _check_logs(report: Report, backend: Backend, used_keys: list[str]) -> None:
    """The backend log holds no key or player input, and logs failures by code."""
    logs = backend.logs() if backend.log_path.exists() else ""
    report.check("backend logs: no key", not any(k in logs for k in used_keys),
                 "a key appeared in the backend log")
    report.check("backend logs: no player input", INPUT_MARKER not in logs,
                 "player input appeared in the backend log")
    report.check("backend logs: provider failures were logged with codes",
                 '"error_code": "provider_auth"' in logs, "no provider_request event found")


@contextmanager
def _workdir(path: str | None) -> Iterator[Path]:
    if path:
        Path(path).mkdir(parents=True, exist_ok=True)
        yield Path(path)
    else:
        with tempfile.TemporaryDirectory(prefix="azerpg-smoke-") as folder:
            yield Path(folder)


def main() -> int:
    parser = argparse.ArgumentParser(description="AzeRPG release recovery smoke run")
    parser.add_argument("--report", help="Write the JSON report here.")
    parser.add_argument("--workdir", help="Keep the database and backend log here.")
    args = parser.parse_args()
    with _workdir(args.workdir) as workdir:
        report = run(workdir)
    for check in report.checks:
        mark = "PASS" if check.passed else "FAIL"
        print(f"{mark}  {check.name}" + (f"  ({check.detail})" if check.detail else ""))
    print("passed" if report.passed else "FAILED")
    if args.report:
        Path(args.report).write_text(report.to_json(), encoding="utf-8")
    return 0 if report.passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
