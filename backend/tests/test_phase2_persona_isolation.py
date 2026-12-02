import uuid
import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.core.database import SessionLocal
from app.models.user import User
from app.models.book import Book
from app.api.auth import hash_password, create_access_token


@pytest.fixture(scope="module")
def client():
    with TestClient(app) as c:
        yield c


@pytest.fixture
def db_session():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def _mk_user(db, prefix: str, *, role: str = "customer", user_type: str = "customer", is_admin: bool = False):
    unique = uuid.uuid4().hex[:8]
    u = User(
        email=f"{prefix}_{unique}@test.com",
        password=hash_password("IsoPass123!"),
        name=f"{prefix}_{unique}",
        role=role,
        user_type=user_type,
        active_experience=user_type if role != "provider" else "provider",
        provider_enabled=(role == "provider"),
        provider_status="active" if role == "provider" else "not_enrolled",
        is_admin=is_admin,
        is_verified=True,
        onboarding_completed=True,
    )
    db.add(u)
    db.commit()
    db.refresh(u)
    tok = create_access_token({"sub": u.email, "role": u.role, "user_type": u.user_type, "is_admin": u.is_admin})
    return u, {"Authorization": f"Bearer {tok}"}


def test_student_endpoints_reject_customer_reader_and_provider(client, db_session):
    _, cust_headers = _mk_user(db_session, "iso_cust", user_type="customer")
    _, reader_headers = _mk_user(db_session, "iso_read", user_type="reader")
    _, prov_headers = _mk_user(db_session, "iso_prov", role="provider", user_type="customer")

    student_requests = [
        ("GET", "/student/dashboard", None),
        ("GET", "/student/subjects", None),
        ("POST", "/student/subjects", {"name": "Algorithms"}),
        ("GET", "/student/schedule", None),
        ("POST", "/student/schedule", {"subject_name": "Algo", "topic": "DP", "time_slot": "09:00", "date": "2026-12-05"}),
        ("POST", "/student/schedule/rebalance", None),
        ("GET", "/student/assignments", None),
        ("POST", "/student/assignments", {"title": "Lab 1"}),
        ("GET", "/student/goals", None),
        ("POST", "/student/goals", {"title": "Finish Ch 1"}),
        ("POST", "/ai/study-assistant", {"query": "Explain recursion"}),
        ("PUT", "/users/me/student-profile", {"education_level": "UG", "course": "CS", "subjects": [], "exam_goal": "A+"}),
    ]

    for hdrs in (cust_headers, reader_headers, prov_headers):
        for method, path, body in student_requests:
            res = client.request(method, path, json=body, headers=hdrs)
            assert res.status_code == 403, f"Expected 403 for {method} {path}, got {res.status_code}: {res.text}"


def test_non_student_cannot_self_switch_to_student_via_experience_or_persona(client, db_session):
    _, cust_headers = _mk_user(db_session, "self_cust", user_type="customer")
    _, reader_headers = _mk_user(db_session, "self_read", user_type="reader")

    assert client.put("/users/me/experience", json={"active_experience": "student"}, headers=cust_headers).status_code == 403
    assert client.put("/users/me/experience", json={"active_experience": "student"}, headers=reader_headers).status_code == 403
    assert client.put("/users/me/persona", json={"persona": "student"}, headers=cust_headers).status_code == 403

    # Switching between Customer and Reader (normal marketplace views) remains permitted
    ok_res = client.put("/users/me/experience", json={"active_experience": "reader"}, headers=cust_headers)
    assert ok_res.status_code == 200
    assert ok_res.json()["active_experience"] == "reader"


def test_student_retains_full_marketplace_plus_student_tools(client, db_session):
    student_user, stud_headers = _mk_user(db_session, "iso_stud", user_type="student")

    # Student-specific tools succeed
    assert client.get("/student/dashboard", headers=stud_headers).status_code == 200
    subj = client.post("/student/subjects", json={"name": "Operating Systems"}, headers=stud_headers)
    assert subj.status_code == 201
    assert client.post("/ai/study-assistant", json={"query": "Scheduling algorithms"}, headers=stud_headers).status_code == 200

    # Student can toggle marketplace view and still return to student mode
    to_cust = client.put("/users/me/experience", json={"active_experience": "customer"}, headers=stud_headers)
    assert to_cust.status_code == 200
    assert to_cust.json()["active_experience"] == "customer"
    assert to_cust.json()["user_type"] == "student"

    # Student retains full Customer marketplace endpoints (browse, categories, cart, favorites, orders)
    assert client.get("/books", headers=stud_headers).status_code == 200
    assert client.get("/books/categories", headers=stud_headers).status_code == 200
    assert client.get("/cart", headers=stud_headers).status_code == 200
    assert client.get("/favorites", headers=stud_headers).status_code == 200
    assert client.get("/orders", headers=stud_headers).status_code == 200
    assert client.get("/orders/stats", headers=stud_headers).status_code == 200
