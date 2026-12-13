import os
import sys
import uuid
import pytest
from fastapi.testclient import TestClient

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from app.main import app
from app.core.database import SessionLocal
from app.core.rate_limit import limiter
from app.models.user import User
from app.api.auth import hash_password, create_access_token
from app.api.provider import require_provider
from app.services.recommendation_engine import resolve_effective_persona
from fastapi import HTTPException


@pytest.fixture(scope="module")
def client():
    limiter.enabled = False
    with TestClient(app) as c:
        yield c


def test_registration_accepts_only_three_account_types(client):
    db = SessionLocal()
    created_emails = []
    try:
        # 1. Invalid / obsolete account types are rejected with HTTP 400
        for bad_type in ["reader", "lender", "admin", "invalid_role"]:
            email = f"reject_{bad_type}_{uuid.uuid4().hex[:6]}@example.com"
            res = client.post(
                "/register",
                json={
                    "name": f"Bad {bad_type}",
                    "email": email,
                    "password": "StrongPassword123!",
                    "user_type": bad_type,
                },
            )
            assert res.status_code == 400, f"Expected 400 for user_type={bad_type}, got {res.status_code}"

        # 2. Customer registers cleanly with active_experience="customer"
        cust_email = f"cust_{uuid.uuid4().hex[:6]}@example.com"
        created_emails.append(cust_email)
        cust_res = client.post(
            "/register",
            json={
                "name": "Clara Customer",
                "email": cust_email,
                "password": "StrongPassword123!",
                "user_type": "customer",
            },
        )
        assert cust_res.status_code == 200
        cust_data = cust_res.json()
        assert cust_data["user_type"] == "customer"
        assert cust_data["active_experience"] == "customer"
        assert cust_data["provider_enabled"] is False

        # 3. Student registers cleanly as student
        stud_email = f"stud_{uuid.uuid4().hex[:6]}@example.com"
        created_emails.append(stud_email)
        stud_res = client.post(
            "/register",
            json={
                "name": "Sam Student",
                "email": stud_email,
                "password": "StrongPassword123!",
                "user_type": "student",
                "course": "Computer Science",
                "semester": "Semester 4",
            },
        )
        assert stud_res.status_code == 200
        stud_data = stud_res.json()
        assert stud_data["user_type"] == "student"
        assert stud_data["active_experience"] == "student"
        assert stud_data["provider_enabled"] is False

        # 4. Provider registers cleanly WITHOUT active_experience="provider" redirect trap
        prov_email = f"prov_{uuid.uuid4().hex[:6]}@example.com"
        created_emails.append(prov_email)
        prov_res = client.post(
            "/register",
            json={
                "name": "Priya Provider",
                "email": prov_email,
                "password": "StrongPassword123!",
                "user_type": "provider",
                "phone": "9876543210",
                "address": "10 Archive Road",
            },
        )
        assert prov_res.status_code == 200
        prov_data = prov_res.json()
        assert prov_data["user_type"] == "customer"
        assert prov_data["active_experience"] == "customer"
        assert prov_data["provider_enabled"] is True
        assert prov_data["provider_status"] == "active"
    finally:
        for email in created_emails:
            u = db.query(User).filter(User.email == email).first()
            if u:
                db.delete(u)
                db.commit()
        db.close()


def test_legacy_reader_and_stale_experience_normalization(client):
    db = SessionLocal()
    created_emails = []
    try:
        # 1. Legacy Reader row in DB preserves user_id and normalizes to customer across all endpoints
        legacy_email = f"legacy_reader_{uuid.uuid4().hex[:6]}@example.com"
        created_emails.append(legacy_email)
        legacy_user = User(
            name="Legacy Reader",
            email=legacy_email,
            password=hash_password("StrongPassword123!"),
            role="customer",
            user_type="reader",
            active_experience="reader",
            is_verified=True,
            onboarding_completed=True,
        )
        db.add(legacy_user)
        db.commit()
        db.refresh(legacy_user)
        original_id = legacy_user.id

        login_res = client.post(
            "/login",
            json={"email": legacy_email, "password": "StrongPassword123!"},
        )
        assert login_res.status_code == 200
        login_data = login_res.json()
        assert login_data["id"] == original_id
        assert login_data["user_type"] == "customer"
        assert login_data["active_experience"] == "customer"

        tok = login_data["access_token"]
        me_res = client.get("/auth/me", headers={"Authorization": f"Bearer {tok}"})
        assert me_res.status_code == 200
        assert me_res.json()["user_type"] == "customer"
        assert me_res.json()["active_experience"] == "customer"

        # 2. Customer with stale active_experience='student' never escalates to Student discovery
        stale_email = f"stale_cust_{uuid.uuid4().hex[:6]}@example.com"
        created_emails.append(stale_email)
        stale_cust = User(
            name="Stale Customer",
            email=stale_email,
            password=hash_password("StrongPassword123!"),
            role="customer",
            user_type="customer",
            active_experience="student",
            is_verified=True,
            onboarding_completed=True,
        )
        db.add(stale_cust)
        db.commit()
        db.refresh(stale_cust)

        assert resolve_effective_persona(stale_cust) == "customer"
        stale_tok = create_access_token({"sub": stale_cust.email, "role": "customer", "user_type": "customer"})
        rec_res = client.get("/recommendations/me?limit=5", headers={"Authorization": f"Bearer {stale_tok}"})
        assert rec_res.status_code == 200
        assert rec_res.json()["user_type"] == "customer"

        # 3. Pending/suspended provider cannot unlock require_provider
        for status in ["pending_approval", "rejected", "suspended"]:
            stale_cust.provider_enabled = True
            stale_cust.provider_status = status
            db.commit()
            db.refresh(stale_cust)
            with pytest.raises(HTTPException) as exc:
                require_provider(user=stale_cust)
            assert exc.value.status_code == 403
    finally:
        for email in created_emails:
            u = db.query(User).filter(User.email == email).first()
            if u:
                db.delete(u)
                db.commit()
        db.close()
