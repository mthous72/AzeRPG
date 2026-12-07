from fastapi.testclient import TestClient

from app.main import create_app


def test_versioned_api_exposes_documented_contract(tmp_path) -> None:
    app = create_app(f"sqlite:///{tmp_path / 'contracts.db'}")
    paths = set(app.openapi()["paths"])

    assert "/api/v1/health" in paths
    assert "/api/v1/campaigns" in paths
    assert "/api/v1/campaigns/{campaign_id}/turns/stream" in paths
    assert all(path.startswith("/api/v1/") for path in paths)


def test_health_contract_is_backend_independent(tmp_path) -> None:
    app = create_app(f"sqlite:///{tmp_path / 'health.db'}")

    with TestClient(app) as client:
        response = client.get("/api/v1/health")

    assert response.status_code == 200
    assert response.json()["status"] == "ok"
    assert response.json()["environment"]
