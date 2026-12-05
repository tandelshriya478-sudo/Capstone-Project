from __future__ import annotations

import sys
from pathlib import Path
from typing import Dict

import pytest
from fastapi.testclient import TestClient

BACKEND_ROOT = Path(__file__).resolve().parents[1]
if str(BACKEND_ROOT) not in sys.path:
    sys.path.insert(0, str(BACKEND_ROOT))

from app.config import Settings
from app.main import create_app


def _verify_test_token(token: str) -> Dict[str, str]:
    if not token.startswith("test:"):
        raise ValueError("Invalid test bearer token.")
    uid = token.split(":", 1)[1].strip()
    if not uid:
        raise ValueError("Empty test UID.")
    return {"uid": uid, "sub": uid}


@pytest.fixture()
def client() -> TestClient:
    settings = Settings(app_env="development", firebase_backend_mode="memory")
    app = create_app(settings)
    app.state.firebase.set_test_token_verifier(_verify_test_token)
    with TestClient(app) as test_client:
        yield test_client


def auth_headers(uid: str) -> Dict[str, str]:
    return {"Authorization": f"Bearer test:{uid}"}
