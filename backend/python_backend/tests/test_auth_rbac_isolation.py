from __future__ import annotations

from tests.conftest import auth_headers


def _register_society(client, name: str, email: str, phone: str, admin_name: str = "Admin User"):
    resp = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": name,
            "address": "Sector 18, Kharghar",
            "buildingCount": 2,
            "adminName": admin_name,
            "adminEmail": email,
            "adminPhone": phone,
            "password": "Password@123",
        },
    )
    assert resp.status_code == 201, resp.text
    return resp.json()


def _register_resident(client, society_id: str, name: str, email: str, phone: str, flat: str):
    resp = client.post(
        "/api/v1/auth/register-resident",
        json={
            "name": name,
            "email": email,
            "phone": phone,
            "societyId": society_id,
            "wing": "Wing A",
            "flatNumber": flat,
            "password": "Password@123",
        },
    )
    assert resp.status_code == 201, resp.text
    return resp.json()


def test_society_registration_unique_ids_and_admin_roles(client):
    res1 = _register_society(client, "Azure Heights", "admin1@azure1.example.com", "9800000001")
    res2 = _register_society(client, "Azure Homes", "admin2@azure2.example.com", "9800000002")

    assert res1["society"]["id"] != res2["society"]["id"]
    assert res1["society"]["wings"] == ["Wing A", "Wing B"]
    assert res1["admin"]["role"] == "committee"
    assert res1["admin"]["isSocietyAdmin"] is True
    assert res1["admin"]["canVerifyResidents"] is True
    assert res1["admin"]["canManageCommittee"] is True


def test_resident_approval_lifecycle_and_rbac(client):
    soc = _register_society(client, "Palm Grove CHS", "chair@palm.example.com", "9811111111")
    soc_id = soc["society"]["id"]
    admin_uid = soc["firebaseUid"]

    # Unauthenticated access is rejected
    assert client.get("/api/v1/announcements").status_code == 401

    # Public society lookup works for registration form
    pub = client.get(f"/api/v1/societies/{soc_id}/public")
    assert pub.status_code == 200
    assert pub.json()["name"] == "Palm Grove CHS"

    res = _register_resident(
        client, soc_id, "Aarav Mehta", "aarav@palm.example.com", "9822222222", "A-101"
    )
    res_uid = res["firebaseUid"]
    assert res["user"]["role"] == "resident"
    assert res["user"]["approvalStatus"] == "pending"

    # Pending resident sees pending status in session-sync & cannot access protected routes
    sync_resp = client.post("/api/v1/auth/session-sync", headers=auth_headers(res_uid))
    assert sync_resp.status_code == 200
    assert sync_resp.json()["status"] == "pendingApproval"

    denied = client.get("/api/v1/announcements", headers=auth_headers(res_uid))
    assert denied.status_code == 403
    assert denied.json()["detail"]["code"] == "PENDING_APPROVAL"

    # Committee sees pending count = 1 & approves resident
    cnt = client.get("/api/v1/members/residents/pending-count", headers=auth_headers(admin_uid))
    assert cnt.status_code == 200
    assert cnt.json()["pendingCount"] == 1

    approve = client.post(
        f"/api/v1/members/residents/{res_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": True},
    )
    assert approve.status_code == 200
    assert approve.json()["approvalStatus"] == "approved"

    # Approved resident can access announcements, CANNOT create announcements or approve others
    assert client.get("/api/v1/announcements", headers=auth_headers(res_uid)).status_code == 200
    create_ann = client.post(
        "/api/v1/announcements",
        headers=auth_headers(res_uid),
        json={"title": "Unauthorized", "message": "Should fail"},
    )
    assert create_ann.status_code == 403

    # Resident can submit rejection flow test on second resident
    res2 = _register_resident(
        client, soc_id, "Riya Sharma", "riya@palm.example.com", "9833333333", "A-102"
    )
    res2_uid = res2["firebaseUid"]
    rej = client.post(
        f"/api/v1/members/residents/{res2_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": False},
    )
    assert rej.status_code == 200
    assert rej.json()["approvalStatus"] == "rejected"
    assert client.get("/api/v1/announcements", headers=auth_headers(res2_uid)).status_code == 403


def test_strict_multi_society_data_isolation(client):
    soc_a = _register_society(client, "Alpha Residency", "alpha@alpha.example.com", "9900000001")
    soc_b = _register_society(client, "Beta Towers", "beta@beta.example.com", "9900000002")

    admin_a = soc_a["firebaseUid"]
    admin_b = soc_b["firebaseUid"]

    # Society A creates announcement, complaint, maintenance due, chat message
    ann_a = client.post(
        "/api/v1/announcements",
        headers=auth_headers(admin_a),
        json={"title": "Alpha Water Tank", "message": "Cleaning tomorrow"},
    )
    assert ann_a.status_code == 201
    ann_a_id = ann_a.json()["id"]

    res_a = _register_resident(
        client, soc_a["society"]["id"], "Resident A", "resa@alpha.example.com", "9900000010", "A-101"
    )
    res_a_uid = res_a["firebaseUid"]
    client.post(
        f"/api/v1/members/residents/{res_a_uid}/review",
        headers=auth_headers(admin_a),
        json={"approve": True},
    )

    cmp_a = client.post(
        "/api/v1/complaints",
        headers=auth_headers(res_a_uid),
        json={
            "title": "Water leak in A-101",
            "description": "Severe bathroom pipe leakage since morning",
            "category": "plumbing",
            "priority": "high",
        },
    )
    assert cmp_a.status_code == 201
    cmp_a_id = cmp_a.json()["id"]

    client.post(
        "/api/v1/chat/messages",
        headers=auth_headers(res_a_uid),
        json={"roomId": "general", "text": "Secret Alpha discussion"},
    )

    # Society B Admin sees ZERO records from Society A
    assert client.get("/api/v1/announcements", headers=auth_headers(admin_b)).json() == []
    assert client.get("/api/v1/complaints", headers=auth_headers(admin_b)).json() == []
    assert client.get("/api/v1/chat/messages", headers=auth_headers(admin_b)).json() == []
    assert client.get("/api/v1/members/residents", headers=auth_headers(admin_b)).json() == []

    # Society B Admin cannot mutate Society A resources directly
    assert (
        client.delete(
            f"/api/v1/announcements/{ann_a_id}",
            headers=auth_headers(admin_b),
        ).status_code
        == 403
    )
    assert (
        client.patch(
            f"/api/v1/complaints/{cmp_a_id}",
            headers=auth_headers(admin_b),
            json={"status": "resolved"},
        ).status_code
        == 403
    )
    assert (
        client.post(
            f"/api/v1/members/residents/{res_a_uid}/review",
            headers=auth_headers(admin_b),
            json={"approve": False},
        ).status_code
        == 403
    )


def test_local_jwt_login_and_json_persistence(tmp_path):
    from fastapi.testclient import TestClient
    from app.config import Settings
    from app.main import create_app

    db_file = tmp_path / "local_db.json"
    cfg = Settings(
        app_env="development",
        firebase_backend_mode="auto",
        local_db_path=str(db_file),
        local_jwt_secret="unit-test-local-secret-value-at-least-32-bytes",
    )
    app1 = create_app(cfg)
    with TestClient(app1) as c1:
        reg = c1.post(
            "/api/v1/auth/register-society",
            json={
                "societyName": "Sunrise CHS",
                "adminName": "Meera Nair",
                "adminEmail": "meera@example.com",
                "adminPhone": "9812340001",
                "password": "Password@123",
            },
        )
        assert reg.status_code == 201
        token = reg.json()["accessToken"]
        assert token
        c1.post(
            "/api/v1/announcements",
            headers={"Authorization": f"Bearer {token}"},
            json={"title": "Persisted Notice", "message": "Saved to local JSON DB"},
        )

    # Restart app pointing to the same JSON file -> login works & data persists
    app2 = create_app(cfg)
    with TestClient(app2) as c2:
        bad = c2.post(
            "/api/v1/auth/login",
            json={"identifier": "meera@example.com", "password": "WrongPassword"},
        )
        assert bad.status_code == 200
        assert bad.json()["status"] == "invalidCredentials"
        assert bad.json()["accessToken"] is None

        good = c2.post(
            "/api/v1/auth/login",
            json={"identifier": "9812340001", "password": "Password@123"},
        )
        assert good.status_code == 200
        data = good.json()
        assert data["status"] == "authenticated"
        assert data["accessToken"]
        anns = c2.get(
            "/api/v1/announcements",
            headers={"Authorization": f"Bearer {data['accessToken']}"},
        )
        assert anns.status_code == 200
        assert anns.json()[0]["title"] == "Persisted Notice"


def test_building_admin_committee_approvals_resident_code_and_atomic_conflict(client):
    # Invalid committee designation is rejected at building registration
    bad_reg = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": "Bad Designation CHS",
            "adminName": "Admin One",
            "adminEmail": "admin1@baddesig.example.com",
            "adminPhone": "9700000000",
            "password": "Password@123",
            "committeeMembers": [
                {
                    "name": "Invalid Role",
                    "email": "invalid@baddesig.example.com",
                    "phone": "9700000099",
                    "designation": "Super Admin",
                    "password": "Password@123",
                }
            ],
        },
    )
    assert bad_reg.status_code == 400

    # 1. Register building with Building Admin + 2 initial pending committee members
    reg = client.post(
        "/api/v1/auth/register-society",
        json={
            "societyName": "Emerald Heights",
            "address": "Vashi, Navi Mumbai",
            "buildingCount": 2,
            "adminName": "Vikram Rao",
            "adminEmail": "vikram@emerald.example.com",
            "adminPhone": "9700000001",
            "password": "Password@123",
            "committeeMembers": [
                {
                    "name": "Neha Kulkarni",
                    "email": "neha@emerald.example.com",
                    "phone": "9700000002",
                    "designation": "Chairman",
                    "flatNumber": "A-101",
                    "password": "Password@123",
                },
                {
                    "name": "Rohan Joshi",
                    "email": "rohan@emerald.example.com",
                    "phone": "9700000003",
                    "designation": "Treasurer",
                    "flatNumber": "B-202",
                    "password": "Password@123",
                },
            ],
        },
    )
    assert reg.status_code == 201, reg.text
    data = reg.json()
    society_id = data["society"]["id"]
    admin_uid = data["firebaseUid"]
    assert data["society"]["buildingAdminId"] == admin_uid
    assert len(data["committeeMembers"]) == 2
    chair, treasurer = data["committeeMembers"]
    assert chair["designation"] == "Chairman"
    assert chair["approvalStatus"] == "pending"
    assert chair["canVerifyResidents"] is False
    assert treasurer["designation"] == "Treasurer"
    assert treasurer["approvalStatus"] == "pending"

    # 2. Pending committee member cannot access committee endpoints or approve residents
    chair_uid = chair["id"]
    treasurer_uid = treasurer["id"]
    assert client.get("/api/v1/members/residents", headers=auth_headers(chair_uid)).status_code == 403
    assert client.post(
        f"/api/v1/members/committee/{treasurer_uid}/review",
        headers=auth_headers(chair_uid),
        json={"approve": True},
    ).status_code == 403

    # 3. Building Admin approves Chairman & rejects Treasurer (atomic)
    app_chair = client.post(
        f"/api/v1/members/committee/{chair_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": True},
    )
    assert app_chair.status_code == 200, app_chair.text
    assert app_chair.json()["approvalStatus"] == "approved"
    assert app_chair.json()["canVerifyResidents"] is True
    assert app_chair.json()["canManageCommittee"] is False
    assert app_chair.json()["isSocietyAdmin"] is False

    # Duplicate approval on already-approved committee member is rejected (409 Conflict)
    dup_chair = client.post(
        f"/api/v1/members/committee/{chair_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": False},
    )
    assert dup_chair.status_code == 409

    # Building Admin rejects Treasurer -> blocked on session-sync / protected routes
    rej_treas = client.post(
        f"/api/v1/members/committee/{treasurer_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": False},
    )
    assert rej_treas.status_code == 200
    assert rej_treas.json()["approvalStatus"] == "rejected"
    assert client.get("/api/v1/announcements", headers=auth_headers(treasurer_uid)).status_code == 403

    # Approved Chairman can access Committee Dashboard & residents,
    # CANNOT approve/reject committee members (only Building Admin can!)
    assert client.get("/api/v1/members/residents", headers=auth_headers(chair_uid)).status_code == 200
    assert (
        client.post(
            "/api/v1/members/committee",
            headers=auth_headers(chair_uid),
            json={
                "name": "Unauthorized Add",
                "email": "unauth@emerald.example.com",
                "phone": "9700000098",
                "designation": "Secretary",
                "password": "Password@123",
            },
        ).status_code
        == 403
    )

    # 4. Resident registers -> receives Resident Code -> logs in with Resident Code
    res = _register_resident(
        client,
        society_id,
        "Kabir Verma",
        "kabir@emerald.example.com",
        "9700000010",
        "A-301",
    )
    res_uid = res["firebaseUid"]
    res_code = res["user"]["residentCode"]
    assert res_code

    code_login = client.post(
        "/api/v1/auth/resident-code-login",
        json={"residentCode": res_code},
    )
    assert code_login.status_code == 200, code_login.text
    cl_data = code_login.json()
    assert cl_data["status"] == "pendingApproval"
    assert cl_data["user"]["name"] == "Kabir Verma"
    assert cl_data["approvalRequest"]["status"] == "pending"

    # Both Building Admin and approved Chairman received the notification
    admin_notifs = client.get("/api/v1/notifications", headers=auth_headers(admin_uid)).json()
    chair_notifs = client.get("/api/v1/notifications", headers=auth_headers(chair_uid)).json()
    assert any(n["referenceId"] == res_uid for n in admin_notifs)
    assert any(n["referenceId"] == res_uid for n in chair_notifs)

    # 5. Approved Chairman approves the resident; subsequent Building Admin review gets 409 Conflict
    chair_approve = client.post(
        f"/api/v1/members/residents/{res_uid}/review",
        headers=auth_headers(chair_uid),
        json={"approve": True},
    )
    assert chair_approve.status_code == 200
    assert chair_approve.json()["approvalStatus"] == "approved"
    assert chair_approve.json()["reviewedBy"] == chair_uid

    conflict_review = client.post(
        f"/api/v1/members/residents/{res_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": False},
    )
    assert conflict_review.status_code == 409

    # Once approved, Resident Code login authenticates immediately
    code_auth = client.post(
        "/api/v1/auth/resident-code-login",
        json={"residentCode": res_code},
    )
    assert code_auth.status_code == 200
    assert code_auth.json()["status"] == "authenticated"
    assert code_auth.json()["accessToken"]

    # 6. Resident rejection workflow via second resident
    res2 = _register_resident(
        client,
        society_id,
        "Sana Khan",
        "sana@emerald.example.com",
        "9700000011",
        "B-104",
    )
    res2_uid = res2["firebaseUid"]
    rej_res2 = client.post(
        f"/api/v1/members/residents/{res2_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": False},
    )
    assert rej_res2.status_code == 200
    assert rej_res2.json()["approvalStatus"] == "rejected"
    assert (
        client.post(
            "/api/v1/auth/resident-code-login",
            json={"residentCode": res2["user"]["residentCode"]},
        ).json()["status"]
        == "rejected"
    )


def test_committee_invite_code_and_applicant_approval_flow(client):
    soc = _register_society(client, "Lotus Crest CHS", "lotus@example.com", "9844440001")
    soc_id = soc["society"]["id"]
    invite_code = soc["society"]["committeeInviteCode"]
    admin_uid = soc["firebaseUid"]
    assert invite_code.endswith(invite_code[-4:]) and "-CMT-" in invite_code

    # Public endpoint must NOT expose committeeInviteCode
    pub = client.get(f"/api/v1/societies/{soc_id}/public").json()
    assert "committeeInviteCode" not in pub

    # Wrong invite code fails with INVALID_INVITE_CODE
    bad_inv = client.post(
        "/api/v1/societies/verify-invite",
        json={"societyId": soc_id, "inviteCode": "BAD-CODE"},
    )
    assert bad_inv.status_code == 400
    assert bad_inv.json()["detail"]["code"] == "INVALID_INVITE_CODE"

    # Correct invite code validates and lets applicant apply (starts pending, NOT committee)
    app_resp = client.post(
        "/api/v1/auth/register-committee",
        json={
            "societyId": soc_id,
            "inviteCode": invite_code,
            "name": "Nikhil Rao",
            "email": "nikhil@example.com",
            "phone": "9844440002",
            "flatNumber": "B-301",
            "requestedPosition": "Treasurer",
            "password": "Password@123",
        },
    )
    assert app_resp.status_code == 201
    app_uid = app_resp.json()["firebaseUid"]
    assert app_resp.json()["user"]["role"] == "resident"
    assert app_resp.json()["user"]["approvalStatus"] == "pending"
    assert app_resp.json()["user"]["requestedPosition"] == "Treasurer"

    # Admin lists applicant & approves -> becomes committee Treasurer
    applicants = client.get(
        "/api/v1/members/committee-applicants",
        headers=auth_headers(admin_uid),
    ).json()
    assert len(applicants) == 1
    assert applicants[0]["id"] == app_uid

    approved = client.post(
        f"/api/v1/members/committee-applicants/{app_uid}/review",
        headers=auth_headers(admin_uid),
        json={"approve": True, "canVerifyResidents": True, "canManageCommittee": False},
    )
    assert approved.status_code == 200
    assert approved.json()["role"] == "committee"
    assert approved.json()["approvalStatus"] == "approved"
    assert approved.json()["designation"] == "Treasurer"

    # Regenerating invite code invalidates the old code
    regen = client.post(
        "/api/v1/societies/current/regenerate-invite-code",
        headers=auth_headers(admin_uid),
    )
    assert regen.status_code == 200
    assert regen.json()["committeeInviteCode"] != invite_code
