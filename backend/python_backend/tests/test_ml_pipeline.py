from __future__ import annotations

from datetime import datetime, timedelta, timezone

from tests.conftest import auth_headers


def _create_society_and_resident(client):
    soc = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": "ML Heights CHS",
            "adminName": "Admin ML",
            "adminEmail": "adminml@example.com",
            "adminPhone": "9600000001",
            "password": "Password@123",
        },
    ).json()
    soc_id = soc["society"]["id"]
    admin_uid = soc["firebaseUid"]

    res = client.post(
        "/api/v1/auth/register-resident",
        json={
            "name": "Resident ML",
            "email": "resml@example.com",
            "phone": "9600000002",
            "societyId": soc_id,
            "flatNumber": "A-105",
            "password": "Password@123",
        },
    ).json()
    res_uid = res["firebaseUid"]
    client.post(
        f"/api/v1/members/residents/{res_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": True},
    )
    return admin_uid, res_uid


def test_scikit_learn_classification_priority_and_feedback(client):
    admin_uid, res_uid = _create_society_and_resident(client)

    # 1. Classify plumbing urgent complaint
    cls_resp = client.post(
        "/api/v1/ml/complaints/classify",
        headers=auth_headers(res_uid),
        json={
            "title": "Water pipe leakage in kitchen sink",
            "description": "Urgent continuous flooding from pipe joint under sink",
        },
    )
    assert cls_resp.status_code == 200
    cls_data = cls_resp.json()
    assert cls_data["predictedCategory"] == "plumbing"
    assert cls_data["standardCategory"] == "Plumbing"
    assert cls_data["predictedPriority"] == "high"
    assert "synthetic" in cls_data["modelNotice"].lower()

    # 2. Submit complaint with omitted category/priority -> auto-predicted via ML
    cmp_resp = client.post(
        "/api/v1/complaints",
        headers=auth_headers(res_uid),
        json={
            "title": "Short circuit sparks near basement meter box",
            "description": "Electrical sparks and burning wire smell",
        },
    )
    assert cmp_resp.status_code == 201
    cmp_data = cmp_resp.json()
    assert cmp_data["predictedCategory"] == "electrical"
    assert cmp_data["category"] == "electrical"
    assert cmp_data["predictedPriority"] == "high"

    # 3. Committee submits correction feedback & retrains
    fb_resp = client.post(
        "/api/v1/ml/complaints/feedback",
        headers=auth_headers(admin_uid),
        json={
            "complaintId": cmp_data["id"],
            "correctedCategory": "security",
            "correctedPriority": "medium",
        },
    )
    assert fb_resp.status_code == 201

    retrain = client.post("/api/v1/ml/retrain", headers=auth_headers(admin_uid))
    assert retrain.status_code == 200
    assert retrain.json()["categoryModel"]["committeeFeedbackSamples"] == 1
    assert retrain.json()["categoryModel"]["holdoutAccuracy"] > 0.0

    # 4. Resident cannot access committee-only ML metrics
    assert client.get("/api/v1/ml/metrics", headers=auth_headers(res_uid)).status_code == 403
    metrics = client.get("/api/v1/ml/metrics", headers=auth_headers(admin_uid))
    assert metrics.status_code == 200
    assert "holdoutMacroF1" in metrics.json()["categoryClassifier"]


def test_pandas_numpy_society_analytics(client):
    admin_uid, res_uid = _create_society_and_resident(client)
    due_date = (datetime.now(timezone.utc) + timedelta(days=7)).isoformat()

    due = client.post(
        "/api/v1/billing/maintenance",
        headers=auth_headers(admin_uid),
        json={
            "flatNumber": "A-105",
            "residentName": "Resident ML",
            "billingMonth": "Dec 2026",
            "amount": 5000,
            "dueDate": due_date,
        },
    ).json()
    client.post(f"/api/v1/billing/maintenance/{due['id']}/pay", headers=auth_headers(res_uid))

    client.post(
        "/api/v1/billing/electricity",
        headers=auth_headers(admin_uid),
        json={
            "flatNumber": "A-105",
            "residentName": "Resident ML",
            "billingMonth": "Dec 2026",
            "previousReading": 500,
            "currentReading": 700,
            "ratePerUnit": 8.0,
            "fixedCharges": 100.0,
            "dueDate": due_date,
        },
    )

    summary = client.get("/api/v1/analytics/summary", headers=auth_headers(admin_uid))
    assert summary.status_code == 200
    data = summary.json()
    assert data["maintenance"]["collected"] == 5000.0
    assert data["maintenance"]["collectionRatePercent"] == 100.0
    assert data["electricity"]["totalUnitsConsumed"] == 200.0
    assert data["ledger"]["totalIncome"] == 5000.0
