from __future__ import annotations

import os
from pathlib import Path

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient

from app.config import Settings
from app.database.database import check_db_connection, create_db_engine
from app.main import create_app
from app.models.db_models import COLLECTION_MODEL_MAP


def test_settings_database_url_escaping_and_normalization():
    cfg = Settings(
        app_env="development",
        firebase_backend_mode="memory",
        pg_host="127.0.0.1",
        pg_port=5432,
        pg_db="society_management",
        pg_user="postgres",
        pg_password="p@ss:w#rd/123",
    )
    assert cfg.has_postgres_config is True
    url = cfg.effective_database_url
    assert url is not None
    assert "p%40ss%3Aw%23rd%2F123" in url
    assert url.startswith("postgresql+psycopg2://")

    cfg_raw = Settings(
        app_env="development",
        firebase_backend_mode="memory",
        database_url="postgres://user:secret@localhost:5432/society_db",
    )
    assert (
        cfg_raw.effective_database_url
        == "postgresql+psycopg2://user:secret@localhost:5432/society_db"
    )


def _run_alembic_upgrade(db_url: str) -> None:
    backend_dir = Path(__file__).resolve().parent.parent
    alembic_cfg = Config(str(backend_dir / "alembic.ini"))
    alembic_cfg.set_main_option("script_location", str(backend_dir / "alembic"))
    alembic_cfg.set_main_option("sqlalchemy.url", db_url)
    command.upgrade(alembic_cfg, "head")


def test_alembic_migration_and_sqlalchemy_repository_end_to_end(tmp_path):
    db_file = tmp_path / "society_test.sqlite3"
    db_url = f"sqlite:///{db_file.as_posix()}"

    # Verify Alembic migration creates all 24 ORM tables cleanly and is idempotent.
    _run_alembic_upgrade(db_url)
    _run_alembic_upgrade(db_url)

    engine = create_db_engine(db_url)
    ok, err = check_db_connection(engine)
    assert ok is True
    assert err is None
    assert len(COLLECTION_MODEL_MAP) == 24

    cfg = Settings(
        app_env="development",
        db_backend="postgres",
        firebase_backend_mode="auto",
        database_url=db_url,
        local_jwt_secret="sqlalchemy-integration-test-jwt-secret-key-32bytes",
    )

    app1 = create_app(cfg)
    with TestClient(app1) as c1:
        health = c1.get("/health")
        assert health.status_code == 200
        assert health.json()["persistenceMode"] == "postgres"
        assert health.json()["databaseConnected"] is True

        health_v1 = c1.get("/api/v1/health")
        assert health_v1.status_code == 200
        assert health_v1.json()["status"] == "ok"

        # Register Society + Committee Admin
        reg_soc = c1.post(
            "/api/v1/auth/register-society",
            json={
                "societyName": "Greenwood Towers",
                "address": "Sector 10, Navi Mumbai",
                "regNo": "MH/TEST/001",
                "buildingCount": 2,
                "adminName": "Asha Kulkarni",
                "adminEmail": "asha@greenwood.example.com",
                "adminPhone": "9820001111",
                "password": "Password@123",
                "designation": "Chairman",
            },
        )
        assert reg_soc.status_code == 201, reg_soc.text
        admin_token = reg_soc.json()["accessToken"]
        society_id = reg_soc.json()["society"]["id"]
        admin_headers = {"Authorization": f"Bearer {admin_token}"}

        # Register Resident -> Pending Approval
        reg_res = c1.post(
            "/api/v1/auth/register-resident",
            json={
                "societyId": society_id,
                "name": "Rohan Deshmukh",
                "email": "rohan@greenwood.example.com",
                "phone": "9820002222",
                "password": "Password@123",
                "wing": "Wing A",
                "flatNumber": "A-301",
                "ownershipStatus": "owner",
            },
        )
        assert reg_res.status_code == 201, reg_res.text
        resident_id = reg_res.json()["user"]["id"]

        # Duplicate email rejected
        dup = c1.post(
            "/api/v1/auth/register-resident",
            json={
                "societyId": society_id,
                "name": "Dup Rohan",
                "email": "rohan@greenwood.example.com",
                "phone": "9820003333",
                "password": "Password@123",
                "wing": "Wing A",
                "flatNumber": "A-302",
                "ownershipStatus": "owner",
            },
        )
        assert dup.status_code == 409

        # Committee approves resident atomically
        approved = c1.post(
            f"/api/v1/members/residents/{resident_id}/review",
            headers=admin_headers,
            json={"approve": True},
        )
        assert approved.status_code == 200, approved.text
        assert approved.json()["approvalStatus"] == "approved"
        resident_code = approved.json()["residentCode"]
        assert resident_code

        # Resident logs in with email/password + resident code
        login_res = c1.post(
            "/api/v1/auth/login",
            json={"identifier": "rohan@greenwood.example.com", "password": "Password@123"},
        )
        assert login_res.status_code == 200
        assert login_res.json()["status"] == "authenticated"
        res_token = login_res.json()["accessToken"]
        res_headers = {"Authorization": f"Bearer {res_token}"}

        code_login = c1.post(
            "/api/v1/auth/resident-code-login",
            json={"residentCode": resident_code},
        )
        assert code_login.status_code == 200
        assert code_login.json()["status"] == "authenticated"

        # Notice creation
        notice = c1.post(
            "/api/v1/announcements",
            headers=admin_headers,
            json={
                "title": "Water Tank Maintenance",
                "message": "Supply paused Sunday 10am-1pm.",
                "category": "Utility",
                "audience": "All",
                "isPinned": True,
            },
        )
        assert notice.status_code == 201, notice.text

        # Complaint submission
        comp = c1.post(
            "/api/v1/complaints",
            headers=res_headers,
            json={
                "title": "Corridor light flickering",
                "description": "LED tube outside A-301 flickers continuously.",
            },
        )
        assert comp.status_code == 201, comp.text

        # Support issue creation & voice message submission
        issue = c1.post(
            "/api/v1/support/issues",
            headers=res_headers,
            json={
                "category": "Billing & Receipts",
                "subject": "Need duplicate receipt copy",
                "description": "Please regenerate receipt for last month maintenance bill.",
                "priority": "high",
            },
        )
        assert issue.status_code == 201, issue.text
        issue_id = issue.json()["id"]

        voice = c1.post(
            "/api/v1/support/voice-messages",
            headers=res_headers,
            json={
                "roomId": "general",
                "recipientScope": "committee",
                "title": "Gate Visitor Note",
                "transcript": "Expecting furniture delivery at Main Gate at 5 PM.",
                "durationSeconds": 12,
            },
        )
        assert voice.status_code == 201, voice.text
        voice_id = voice.json()["id"]

        # Committee resolves support issue
        resolved = c1.patch(
            f"/api/v1/support/issues/{issue_id}",
            headers=admin_headers,
            json={
                "status": "resolved",
                "resolutionNote": "Duplicate PDF sent to your email.",
            },
        )
        assert resolved.status_code == 200
        assert resolved.json()["status"] == "resolved"

    # Restart app against SAME SQL database -> verify full persistence across restarts
    app2 = create_app(cfg)
    with TestClient(app2) as c2:
        login_res2 = c2.post(
            "/api/v1/auth/login",
            json={"identifier": "rohan@greenwood.example.com", "password": "Password@123"},
        )
        assert login_res2.status_code == 200
        res_headers2 = {"Authorization": f"Bearer {login_res2.json()['accessToken']}"}

        notices = c2.get("/api/v1/announcements", headers=res_headers2)
        assert notices.status_code == 200
        assert len(notices.json()) == 1
        assert notices.json()[0]["title"] == "Water Tank Maintenance"

        complaints = c2.get("/api/v1/complaints", headers=res_headers2)
        assert complaints.status_code == 200
        assert len(complaints.json()) == 1

        issues = c2.get("/api/v1/support/issues", headers=res_headers2)
        assert issues.status_code == 200
        assert len(issues.json()) == 1
        assert issues.json()[0]["status"] == "resolved"

        voices = c2.get("/api/v1/support/voice-messages", headers=res_headers2)
        assert voices.status_code == 200
        assert len(voices.json()) == 1
        assert voices.json()[0]["id"] == voice_id

        del_voice = c2.delete(
            f"/api/v1/support/voice-messages/{voice_id}",
            headers=res_headers2,
        )
        assert del_voice.status_code == 204


def test_live_postgresql_connection_when_configured():
    """Tests live PostgreSQL connection ONLY when PG credentials are configured in env/.env."""
    settings = Settings()
    env_file = Path(__file__).resolve().parent.parent / ".env"
    if not env_file.is_file() and not (
        os.getenv("DATABASE_URL") or os.getenv("PG_PASSWORD")
    ):
        pytest.skip("PostgreSQL .env credentials not configured yet (manual setup pending).")
    if not settings.has_postgres_config:
        pytest.skip("PostgreSQL credentials in .env are incomplete or empty.")

    ok, err = check_db_connection(create_db_engine(settings=settings))
    assert ok is True, f"Live PostgreSQL connection failed: {err}"
