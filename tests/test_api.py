from __future__ import annotations

import re

from fastapi.testclient import TestClient

from driftline.app import create_app
from driftline.config import Settings


def _client(tmp_path) -> TestClient:
    settings = Settings(db_path=tmp_path / "api.db")
    return TestClient(create_app(settings))


def test_health_and_static_index(tmp_path):
    with _client(tmp_path) as client:
        health = client.get("/api/health")
        assert health.status_code == 200
        assert health.json()["status"] == "ok"
        assert health.json()["llm_provider"] == "noop"

        index = client.get("/")
        assert index.status_code == 200
        assert "Driftline" in index.text
        assert "three.module.js" not in index.text  # no remote script tags


def test_static_ui_assets_are_served_locally(tmp_path):
    with _client(tmp_path) as client:
        index = client.get("/")
        assert index.status_code == 200
        assert not re.search(r'(?:href|src)="https?://', index.text)

        refs = sorted(set(re.findall(r'(?:href|src)="(/static/[^"]+)"', index.text)))
        assert "/static/styles.css" in refs
        assert "/static/js/app.js" in refs
        for ref in refs:
            response = client.get(ref)
            assert response.status_code == 200, ref
            assert response.content

        for path in [
            "/static/lenses.css",
            "/static/inspector.css",
            "/static/js/api.js",
            "/static/js/capture.js",
            "/static/js/drawer.js",
            "/static/js/inspector.js",
            "/static/js/lenses/gravity.js",
            "/static/js/lenses/trajectory.js",
            "/static/js/lenses/temperature.js",
            "/static/js/lenses/headspace.js",
            "/static/vendor/three.module.js",
            "/static/vendor/MANIFEST.md",
            "/static/vendor/THREE-LICENSE.txt",
        ]:
            response = client.get(path)
            assert response.status_code == 200, path
            assert response.content


def test_capture_validates_content_and_optional_temperature(tmp_path):
    with _client(tmp_path) as client:
        blank = client.post("/api/thoughts", json={"content": "   "})
        assert blank.status_code == 422

        too_long = client.post("/api/thoughts", json={"content": "x" * 4001})
        assert too_long.status_code == 422

        bad_temperature = client.post(
            "/api/thoughts", json={"content": "A thought", "temperature": 6}
        )
        assert bad_temperature.status_code == 422

        created = client.post(
            "/api/thoughts",
            json={
                "content": "  I am worried I will not sleep tonight.  ",
                "temperature": 2,
            },
        )
        assert created.status_code == 201
        body = created.json()
        assert body["content"] == "I am worried I will not sleep tonight."
        assert body["state"] == "tension"
        assert body["state_origin"] == "inferred"
        assert body["temperature"] == 2
        assert body["content_hash"]
        assert body["id"]

        default_thought = client.post("/api/thoughts", json={"content": "The room was quiet."})
        assert default_thought.status_code == 201
        default_body = default_thought.json()
        assert default_body["state"] == "spark"
        assert default_body["temperature"] is None
        assert default_body["state_confidence"] <= 0.4

        listed = client.get("/api/thoughts")
        assert listed.status_code == 200
        assert len(listed.json()) == 2
        assert listed.json()[0]["id"] == default_body["id"]


def test_state_override_and_missing_thought(tmp_path):
    with _client(tmp_path) as client:
        created = client.post("/api/thoughts", json={"content": "A loose thought."}).json()
        overridden = client.patch(
            f"/api/thoughts/{created['id']}/state", json={"state": "decision"}
        )
        assert overridden.status_code == 200
        body = overridden.json()
        assert body["state"] == "decision"
        assert body["state_origin"] == "user"
        assert body["state_confidence"] is None

        invalid = client.patch(
            f"/api/thoughts/{created['id']}/state", json={"state": "unknown"}
        )
        assert invalid.status_code == 422
        missing = client.patch("/api/thoughts/missing/state", json={"state": "anchor"})
        assert missing.status_code == 404


def test_suggested_edge_accept_reject_flow(tmp_path):
    with _client(tmp_path) as client:
        first = client.post(
            "/api/thoughts",
            json={
                "content": (
                    "Maybe I could try a painting practice on Sundays, "
                    "but I keep thinking it must be productive."
                )
            },
        )
        assert first.status_code == 201
        second = client.post(
            "/api/thoughts",
            json={
                "content": (
                    "Imagine painting on Sundays with no pressure; "
                    "maybe just play and practice."
                )
            },
        )
        assert second.status_code == 201

        edges = client.get("/api/edges").json()
        assert edges, "similar capture pair should produce a suggested edge"
        edge = edges[0]
        assert edge["status"] == "suggested"
        assert edge["kind"] in {"echoes", "pulls_toward", "rubs_against", "steadies"}

        accepted = client.post(f"/api/edges/{edge['id']}/accept")
        assert accepted.status_code == 200
        assert accepted.json()["status"] == "accepted"
        assert accepted.json()["decided_at"] is not None

        rejected = client.post(f"/api/edges/{edge['id']}/reject")
        assert rejected.status_code == 200
        assert rejected.json()["status"] == "rejected"

        manual_run = client.post("/api/inference/run")
        assert manual_run.status_code == 200
        assert manual_run.json()["suggestion_count"] >= 1
        still_rejected = next(
            item for item in client.get("/api/edges").json() if item["id"] == edge["id"]
        )
        assert still_rejected["status"] == "rejected"

        missing = client.post("/api/edges/missing/accept")
        assert missing.status_code == 404


def test_lens_endpoints_return_expected_shapes_and_validate_window(tmp_path):
    with _client(tmp_path) as client:
        for index in range(3):
            client.post(
                "/api/thoughts",
                json={
                    "content": (
                        f"Tense about work email piling up again; overwhelmed "
                        f"and stuck on boundaries {index}."
                    )
                },
            )
        gravity = client.get("/api/lenses/gravity")
        assert gravity.status_code == 200
        assert "clusters" in gravity.json()
        assert gravity.json()["window_days"] == 30

        trajectory = client.get("/api/lenses/trajectory?days=30")
        assert trajectory.status_code == 200
        assert {"threads", "edges", "decisions", "events"} <= trajectory.json().keys()

        temperature = client.get("/api/lenses/temperature")
        assert temperature.status_code == 200
        assert {"points", "daily", "anchors", "fog_loops"} <= temperature.json().keys()

        headspace = client.get("/api/lenses/headspace")
        assert headspace.status_code == 200
        assert {"clusters", "points", "bridges"} <= headspace.json().keys()

        invalid = client.get("/api/lenses/gravity?days=0")
        assert invalid.status_code == 422
