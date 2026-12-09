from fastapi import FastAPI
from fastapi.testclient import TestClient


def test_versioned_api_exposes_documented_contract(app: FastAPI) -> None:
    paths = set(app.openapi()["paths"])

    assert "/api/v1/health" in paths
    assert "/api/v1/campaigns" in paths
    assert "/api/v1/campaigns/{campaign_id}/turns/stream" in paths
    assert all(path.startswith("/api/v1/") for path in paths)


def test_health_contract_is_backend_independent(client: TestClient) -> None:
    response = client.get("/api/v1/health")

    assert response.status_code == 200
    assert response.json()["status"] == "ok"
    assert response.json()["environment"]
