from __future__ import annotations

from datetime import datetime, timedelta, timezone

from tests.conftest import auth_headers


def _setup_society_with_two_residents(client):
    soc = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": "Green Park CHS",
            "adminName": "Priya Deshmukh",
            "adminEmail": "priya@greenpark.example.com",
            "adminPhone": "9700000001",
            "password": "Password@123",
        },
    ).json()
    soc_id = soc["society"]["id"]
    admin_uid = soc["firebaseUid"]

    r1 = client.post(
        "/api/v1/auth/register-resident",
        json={
            "name": "Kabir Joshi",
            "email": "kabir@greenpark.example.com",
            "phone": "9700000002",
            "societyId": soc_id,
            "wing": "Wing A",
            "flatNumber": "A-402",
            "password": "Password@123",
        },
    ).json()
    r2 = client.post(
        "/api/v1/auth/register-resident",
        json={
            "name": "Neha Kulkarni",
            "email": "neha@greenpark.example.com",
            "phone": "9700000003",
            "societyId": soc_id,
            "wing": "Wing B",
            "flatNumber": "B-201",
            "password": "Password@123",
        },
    ).json()

    for uid in (r1["firebaseUid"], r2["firebaseUid"]):
        client.post(
            f"/api/v1/members/residents/{uid}/review",
            headers=auth_headers(admin_uid),
            json={"approve": True},
        )
    return soc_id, admin_uid, r1["firebaseUid"], r2["firebaseUid"]


def test_complaints_attachments_and_status_notifications(client):
    _, admin_uid, r1_uid, _ = _setup_society_with_two_residents(client)

    cmp_resp = client.post(
        "/api/v1/complaints",
        headers=auth_headers(r1_uid),
        json={
            "title": "Lobby light short circuit",
            "description": "Sparking near Wing A ground floor switchboard",
            "category": "electrical",
            "priority": "high",
        },
    )
    assert cmp_resp.status_code == 201
    cid = cmp_resp.json()["id"]

    # Reject non-image upload
    bad_up = client.post(
        f"/api/v1/complaints/{cid}/attachments",
        headers=auth_headers(r1_uid),
        files={"file": ("script.txt", b"not an image", "text/plain")},
    )
    assert bad_up.status_code == 400

    # Accept valid image upload
    good_up = client.post(
        f"/api/v1/complaints/{cid}/attachments",
        headers=auth_headers(r1_uid),
        files={"file": ("spark.png", b"\x89PNG\r\n\x1a\nfakeimg", "image/png")},
    )
    assert good_up.status_code == 200
    assert len(good_up.json()["attachmentUrls"]) == 1

    # Committee updates status -> resident gets notification
    upd = client.patch(
        f"/api/v1/complaints/{cid}",
        headers=auth_headers(admin_uid),
        json={
            "status": "inProgress",
            "assignedTo": "Ramesh Electrician",
            "committeeRemark": "Technician assigned",
        },
    )
    assert upd.status_code == 200
    assert upd.json()["status"] == "inProgress"

    notifs = client.get("/api/v1/notifications", headers=auth_headers(r1_uid)).json()
    assert any(n["type"] == "complaint" and n["referenceId"] == cid for n in notifs)


def test_billing_electricity_flat_isolation_and_ledger(client):
    _, admin_uid, r1_uid, r2_uid = _setup_society_with_two_residents(client)
    due_date = (datetime.now(timezone.utc) + timedelta(days=10)).isoformat()

    # Maintenance bill for A-402 and B-201
    due_a = client.post(
        "/api/v1/billing/maintenance",
        headers=auth_headers(admin_uid),
        json={
            "flatNumber": "A-402",
            "residentName": "Kabir Joshi",
            "billingMonth": "Dec 2026",
            "amount": 4500,
            "dueDate": due_date,
        },
    ).json()
    due_b = client.post(
        "/api/v1/billing/maintenance",
        headers=auth_headers(admin_uid),
        json={
            "flatNumber": "B-201",
            "residentName": "Neha Kulkarni",
            "billingMonth": "Dec 2026",
            "amount": 4800,
            "dueDate": due_date,
        },
    ).json()

    # Resident r1 only sees A-402 maintenance dues
    r1_dues = client.get("/api/v1/billing/maintenance", headers=auth_headers(r1_uid)).json()
    assert len(r1_dues) == 1
    assert r1_dues[0]["flatNumber"] == "A-402"

    # Resident r1 cannot pay B-201 bill
    assert (
        client.post(
            f"/api/v1/billing/maintenance/{due_b['id']}/pay",
            headers=auth_headers(r1_uid),
        ).status_code
        == 403
    )

    # Electricity bill calculation & payment
    elec = client.post(
        "/api/v1/billing/electricity",
        headers=auth_headers(admin_uid),
        json={
            "flatNumber": "A-402",
            "residentName": "Kabir Joshi",
            "meterNumber": "MTR-A402",
            "billingMonth": "Dec 2026",
            "previousReading": 1000,
            "currentReading": 1250,
            "ratePerUnit": 8.0,
            "fixedCharges": 100.0,
            "dueDate": due_date,
        },
    )
    assert elec.status_code == 201
    assert elec.json()["unitsConsumed"] == 250.0
    assert elec.json()["amount"] == 2100.0

    pay_due = client.post(
        f"/api/v1/billing/maintenance/{due_a['id']}/pay",
        headers=auth_headers(r1_uid),
    )
    assert pay_due.status_code == 200
    assert pay_due.json()["isPaid"] is True

    pay_elec = client.post(
        f"/api/v1/billing/electricity/{elec.json()['id']}/pay",
        headers=auth_headers(r1_uid),
    )
    assert pay_elec.status_code == 200
    assert pay_elec.json()["isPaid"] is True

    txs = client.get("/api/v1/billing/transactions", headers=auth_headers(r1_uid)).json()
    assert len(txs) == 2


def test_events_documents_chat_and_services_ops(client):
    _, admin_uid, r1_uid, _ = _setup_society_with_two_residents(client)
    now = datetime.now(timezone.utc)

    # Events + Meeting Minutes
    evt = client.post(
        "/api/v1/events",
        headers=auth_headers(admin_uid),
        json={
            "title": "AGM 2026",
            "description": "Annual budget and solar phase 2 approval",
            "eventType": "AGM",
            "venue": "Clubhouse",
            "scheduledAt": (now + timedelta(days=5)).isoformat(),
            "agendaItems": ["Budget", "Solar Phase 2"],
        },
    ).json()
    mom = client.patch(
        f"/api/v1/events/{evt['id']}/minutes",
        headers=auth_headers(admin_uid),
        json={"minutesSummary": "Solar Phase 2 resolution passed unanimously."},
    )
    assert mom.status_code == 200
    assert mom.json()["status"] == "completed"

    # Documents upload
    doc = client.post(
        "/api/v1/documents",
        headers=auth_headers(admin_uid),
        json={
            "title": "AGM 2026 Pack",
            "type": "agm",
            "summary": "Budget and Solar resolutions",
            "content": "Solar Rooftop saves 34% electricity costs.",
            "tags": ["agm", "solar"],
        },
    ).json()
    assert doc["title"] == "AGM 2026 Pack"

    # Community chat
    msg = client.post(
        "/api/v1/chat/messages",
        headers=auth_headers(r1_uid),
        json={"roomId": "general", "text": "Hello neighbors!"},
    )
    assert msg.status_code == 201
    assert client.get("/api/v1/chat/messages", headers=auth_headers(admin_uid)).json()[0]["text"] == "Hello neighbors!"

    # Parking, Domestic Workers, Rentals, Staff
    slot = client.post(
        "/api/v1/services/parking",
        headers=auth_headers(admin_uid),
        json={"slotCode": "P1-A402", "level": "P1", "vehicleType": "fourWheeler"},
    ).json()
    alloc = client.patch(
        f"/api/v1/services/parking/{slot['id']}/allocate",
        headers=auth_headers(admin_uid),
        json={"status": "occupied", "flatNumber": "A-402", "ownerName": "Kabir Joshi"},
    )
    assert alloc.status_code == 200
    assert alloc.json()["status"] == "occupied"

    worker = client.post(
        "/api/v1/services/workers",
        headers=auth_headers(r1_uid),
        json={
            "name": "Sunita Devi",
            "serviceType": "Maid",
            "phone": "9812345678",
            "shiftTiming": "8 AM - 10 AM",
        },
    ).json()
    assert worker["isVerified"] is False
    verified = client.patch(
        f"/api/v1/services/workers/{worker['id']}/verify",
        headers=auth_headers(admin_uid),
    ).json()
    assert verified["isVerified"] is True
    checked_in = client.post(
        f"/api/v1/services/workers/{worker['id']}/attendance",
        headers=auth_headers(r1_uid),
    ).json()
    assert checked_in["isInsidePremises"] is True

    tenant = client.post(
        "/api/v1/services/tenants",
        headers=auth_headers(r1_uid),
        json={
            "flatNumber": "A-402",
            "wing": "Wing A",
            "tenantName": "Rohan Verma",
            "tenantPhone": "9899887766",
            "leaseStart": now.isoformat(),
            "leaseEnd": (now + timedelta(days=365)).isoformat(),
            "monthlyRent": 32000,
        },
    )
    assert tenant.status_code == 201
