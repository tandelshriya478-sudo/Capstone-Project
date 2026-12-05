from __future__ import annotations

from datetime import datetime, timedelta, timezone

from tests.conftest import auth_headers


def _setup_two_societies(client):
    soc_a = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": "Skyline Society",
            "adminName": "Admin A",
            "adminEmail": "admina@example.com",
            "adminPhone": "9500000001",
            "password": "Password@123",
        },
    ).json()
    soc_b = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": "Ocean View Society",
            "adminName": "Admin B",
            "adminEmail": "adminb@example.com",
            "adminPhone": "9500000002",
            "password": "Password@123",
        },
    ).json()

    r1 = client.post(
        "/api/v1/auth/register-resident",
        json={
            "name": "Resident One",
            "email": "res1@example.com",
            "phone": "9500000003",
            "societyId": soc_a["society"]["id"],
            "flatNumber": "A-101",
            "password": "Password@123",
        },
    ).json()
    r2 = client.post(
        "/api/v1/auth/register-resident",
        json={
            "name": "Resident Two",
            "email": "res2@example.com",
            "phone": "9500000004",
            "societyId": soc_a["society"]["id"],
            "flatNumber": "B-202",
            "password": "Password@123",
        },
    ).json()

    for uid in (r1["firebaseUid"], r2["firebaseUid"]):
        client.post(
            f"/api/v1/members/residents/{uid}/review",
            headers=auth_headers(soc_a["firebaseUid"]),
            json={"approve": True},
        )
    return soc_a["firebaseUid"], soc_b["firebaseUid"], r1["firebaseUid"], r2["firebaseUid"]


def test_nltk_chatbot_intents_authorization_and_fallback(client):
    admin_a, admin_b, r1_uid, _ = _setup_two_societies(client)
    due_date = (datetime.now(timezone.utc) + timedelta(days=5)).isoformat()

    # Seed Society A bills for flat A-101 and flat B-202
    client.post(
        "/api/v1/billing/maintenance",
        headers=auth_headers(admin_a),
        json={
            "flatNumber": "A-101",
            "residentName": "Resident One",
            "billingMonth": "Dec 2026",
            "amount": 3500,
            "dueDate": due_date,
        },
    )
    client.post(
        "/api/v1/billing/maintenance",
        headers=auth_headers(admin_a),
        json={
            "flatNumber": "B-202",
            "residentName": "Resident Two",
            "billingMonth": "Dec 2026",
            "amount": 9900,
            "dueDate": due_date,
        },
    )
    client.post(
        "/api/v1/billing/electricity",
        headers=auth_headers(admin_a),
        json={
            "flatNumber": "A-101",
            "residentName": "Resident One",
            "billingMonth": "Dec 2026",
            "previousReading": 100,
            "currentReading": 200,
            "ratePerUnit": 8.0,
            "fixedCharges": 100.0,
            "dueDate": due_date,
        },
    )
    client.post(
        "/api/v1/announcements",
        headers=auth_headers(admin_a),
        json={"title": "Annual Painting Notice", "message": "Starts Monday"},
    )
    client.post(
        "/api/v1/events",
        headers=auth_headers(admin_a),
        json={
            "title": "AGM 2026 Meeting",
            "description": "Yearly financial review",
            "eventType": "AGM",
            "venue": "Clubhouse Hall",
            "scheduledAt": due_date,
        },
    )

    # 1. Resident A-101 gets ONLY A-101 maintenance due (3500), NEVER B-202's (9900)
    maint_q = client.post(
        "/api/v1/ai/chat",
        headers=auth_headers(r1_uid),
        json={"message": "What is my pending maintenance due?"},
    ).json()
    assert maint_q["intent"] == "maintenance_dues"
    assert "3500.00" in maint_q["reply"]
    assert "9900" not in maint_q["reply"]

    # 2. Electricity bill query
    elec_q = client.post(
        "/api/v1/ai/chat",
        headers=auth_headers(r1_uid),
        json={"message": "Check my electricity bill and units consumed"},
    ).json()
    assert elec_q["intent"] == "electricity_bills"
    assert "900.00" in elec_q["reply"]

    # 3. Announcements & Events scoped to Society A
    ann_q = client.post(
        "/api/v1/ai/chat",
        headers=auth_headers(r1_uid),
        json={"message": "Show latest society announcements"},
    ).json()
    assert ann_q["intent"] == "announcements"
    assert "Annual Painting Notice" in ann_q["reply"]

    evt_q = client.post(
        "/api/v1/ai/chat",
        headers=auth_headers(r1_uid),
        json={"message": "When is the next AGM meeting?"},
    ).json()
    assert evt_q["intent"] == "events_meetings"
    assert "AGM 2026 Meeting" in evt_q["reply"]

    # 4. Society B does NOT see Society A's data or invented info
    b_ann_q = client.post(
        "/api/v1/ai/chat",
        headers=auth_headers(admin_b),
        json={"message": "Show latest society announcements"},
    ).json()
    assert "Annual Painting Notice" not in b_ann_q["reply"]
    assert "no announcements" in b_ann_q["reply"].lower()

    # 5. Out-of-scope query returns safe fallback
    fb_q = client.post(
        "/api/v1/ai/chat",
        headers=auth_headers(r1_uid),
        json={"message": "xylophone quantum recipe"},
    ).json()
    assert fb_q["intent"] == "fallback"


def test_nlp_document_search(client):
    admin_a, admin_b, r1_uid, _ = _setup_two_societies(client)
    client.post(
        "/api/v1/documents",
        headers=auth_headers(admin_a),
        json={
            "title": "EV Charging Policy Circular",
            "type": "circular",
            "summary": "Guidelines for basement EV charging points",
            "content": "Residents installing EV chargers must use dedicated meter lines at Rs 9.50 per kWh.",
            "tags": ["ev", "charging", "rules"],
        },
    )
    res = client.post(
        "/api/v1/ai/documents/search",
        headers=auth_headers(r1_uid),
        json={"query": "ev charging meter rules"},
    )
    assert res.status_code == 200
    data = res.json()
    assert len(data) == 1
    assert data[0]["document"]["title"] == "EV Charging Policy Circular"

    # Society B receives zero documents from Society A
    res_b = client.post(
        "/api/v1/ai/documents/search",
        headers=auth_headers(admin_b),
        json={"query": "ev charging"},
    )
    assert res_b.status_code == 200
    assert res_b.json() == []
