"""Release recovery smoke run under pytest (#92).

Starts the real backend process against a fake OpenRouter and plays through
provider failures, a retry, recovery, and a restart in the middle of a turn.
See tools/release_smoke.py and docs/operations/release-recovery-smoke.md.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import release_smoke


def test_release_recovery_smoke(tmp_path: Path) -> None:
    report = release_smoke.run(tmp_path)

    failures = [f"{check.name}: {check.detail}" for check in report.checks if not check.passed]
    assert not failures, "\n".join(failures)
    # Every scenario ran, not just the first few.
    names = {check.name for check in report.checks}
    for scenario, _, _ in release_smoke.FAILURES:
        assert f"{scenario}: turn fails" in names
    assert "restart: the interrupted turn is saved exactly once" in names
